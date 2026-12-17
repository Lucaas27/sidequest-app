import type { ActivityQuery, ErrorBody, ProviderId } from './types';
import { ViatorProvider } from './providers/viator';
import { GeoapifyProvider } from './providers/geoapify';
import { TicketmasterProvider } from './providers/ticketmaster';
import { SkiddleProvider } from './providers/skiddle';
import { ProviderError } from './providers/adapter';
import type { ActivityProvider } from './providers/adapter';
import { verifyBearer } from './auth';
import { checkRateLimit } from './ratelimit';
import type { RateLimiter } from './ratelimit';
import { getActivity, readProviderState, searchActivities } from './activities';
import { buildLogRecord } from './log';
import { runMonitor } from './monitor';
import type { LogInput } from './log';

// Facts the route handlers pass back for the log line. Nothing personal goes in here.
interface Trace {
  rateLimited?: boolean;
  sources?: LogInput['sources'];
}

function rateLimited(): Response {
  const limited = errorResponse(429, 'rate_limited', 'Too many requests; try again shortly');
  limited.headers.set('Retry-After', '60');
  return limited;
}

export interface Env {
  CACHE: KVNamespace;
  // Cloudflare rate limit binding for public routes. Missing means no limit.
  RATE_LIMIT_PUBLIC?: RateLimiter;
  // Per signed-in account limit for /v1/me routes. Missing means no limit.
  RATE_LIMIT_ACCOUNT?: RateLimiter;
  API_VERSION: string;
  MIN_BUILD?: string;
  LATEST_BUILD?: string;
  // Plain var: the Supabase project address. Empty means private routes are off.
  SUPABASE_URL?: string;
  UPDATE_MESSAGE?: string;
  STORE_URL?: string;
  // Worker secret (`wrangler secret put GEOAPIFY_API_KEY`). Never in wrangler.toml.
  GEOAPIFY_API_KEY?: string;
  VIATOR_API_KEY?: string;
  TICKETMASTER_API_KEY?: string;
  SKIDDLE_API_KEY?: string;
  // Worker secret: private webhook for provider alerts. Missing means no alerts.
  ALERT_WEBHOOK_URL?: string;
}

const JSON_HEADERS = { 'content-type': 'application/json; charset=utf-8' };

// Budget for one provider call (see #89 for the aggregator's overall budget).
const PROVIDER_BUDGET_MS = 2500;

// Routes that belong to v1 but whose jobs have not landed yet.
const PLANNED: ReadonlyArray<{ method: string; pattern: RegExp }> = [
  { method: 'GET', pattern: /^\/v1\/me\/saved$/ },
  { method: 'PUT', pattern: /^\/v1\/me\/saved\/[^/]+$/ },
  { method: 'DELETE', pattern: /^\/v1\/me\/saved\/[^/]+$/ },
  { method: 'GET', pattern: /^\/v1\/me\/preferences$/ },
  { method: 'PUT', pattern: /^\/v1\/me\/preferences$/ },
  { method: 'PUT', pattern: /^\/v1\/me\/devices\/[^/]+$/ },
];

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: JSON_HEADERS });
}

export function errorResponse(status: number, code: ErrorBody['error']['code'], message: string): Response {
  const body: ErrorBody = { error: { code, message } };
  return json(body, status);
}

function buildNumber(raw: string | null | undefined, fallback: number): number {
  if (raw === null || raw === undefined || raw.trim() === '') return fallback;
  const value = Number(raw);
  return Number.isSafeInteger(value) && value >= 0 ? value : fallback;
}

function updateConfig(env: Env) {
  return {
    minBuild: buildNumber(env.MIN_BUILD, 0),
    latestBuild: buildNumber(env.LATEST_BUILD, 0),
    ...(env.UPDATE_MESSAGE ? { message: env.UPDATE_MESSAGE } : {}),
    ...(env.STORE_URL ? { storeUrl: env.STORE_URL } : {}),
  };
}

function updateRequired(env: Env): Response {
  return json({ error: { code: 'update_required', message: 'Please update Sidequest to continue' }, ...updateConfig(env) }, 426);
}

function coordinate(url: URL, name: 'lat' | 'lng', limit: number): number | null {
  const raw = url.searchParams.get(name);
  if (raw === null || raw.trim() === '') return null;
  const value = Number(raw);
  return Number.isFinite(value) && Math.abs(value) <= limit ? value : null;
}

function nonnegative(url: URL, name: string): number | undefined | null {
  const raw = url.searchParams.get(name);
  if (raw === null) return undefined;
  const value = Number(raw);
  return raw.trim() && Number.isFinite(value) && value >= 0 ? value : null;
}

function activityProviders(env: Env): ActivityProvider[] {
  const providers: ActivityProvider[] = [];
  if (env.VIATOR_API_KEY) providers.push(new ViatorProvider({ apiKey: env.VIATOR_API_KEY, store: env.CACHE }));
  if (env.TICKETMASTER_API_KEY) providers.push(new TicketmasterProvider({ apiKey: env.TICKETMASTER_API_KEY }));
  if (env.SKIDDLE_API_KEY) providers.push(new SkiddleProvider({ apiKey: env.SKIDDLE_API_KEY }));
  if (env.GEOAPIFY_API_KEY) providers.push(new GeoapifyProvider({ apiKey: env.GEOAPIFY_API_KEY }));
  return providers;
}

async function activityRoute(url: URL, env: Env, context: ExecutionContext, trace: Trace): Promise<Response> {
  const providers = activityProviders(env);
  const services = { store: env.CACHE, providers, defer: (task: Promise<unknown>) => context.waitUntil(task) };
  if (url.pathname !== '/v1/activities') {
    const result = await getActivity(decodeURIComponent(url.pathname.slice('/v1/activities/'.length)), services);
    return new Response(JSON.stringify(result.body), { status: result.status, headers: { ...JSON_HEADERS, ...(result.retryAfter ? { 'retry-after': result.retryAfter } : {}) } });
  }
  const lat = coordinate(url, 'lat', 90);
  const lng = coordinate(url, 'lng', 180);
  const radiusMi = nonnegative(url, 'radius_mi');
  const maxPrice = nonnegative(url, 'max_price');
  const when = url.searchParams.get('when');
  const q = url.searchParams.get('q');
  const category = url.searchParams.get('category');
  if (category && !['Creative', 'Outdoors', 'Food & coffee'].includes(category)) return errorResponse(400, 'bad_request', 'Invalid activity category');
  const from = url.searchParams.get('from');
  const until = url.searchParams.get('until');
  if ((from === null) !== (until === null) || (from && until && (!Number.isFinite(Date.parse(from)) || !Number.isFinite(Date.parse(until)) || Date.parse(from) >= Date.parse(until)))) return errorResponse(400, 'bad_request', 'Invalid activity date window');
  if (lat === null || lng === null || radiusMi === null || maxPrice === null || (when && !['tonight', 'tomorrow', 'weekend'].includes(when)) || (q && q.length > 200)) {
    return errorResponse(400, 'bad_request', 'Invalid activity search filters');
  }
  const query: ActivityQuery = { lat, lng, moods: (url.searchParams.get('moods') ?? '').split(',').map((mood) => mood.trim()).filter(Boolean) };
  if (radiusMi !== undefined) query.radiusMi = radiusMi;
  if (maxPrice !== undefined) query.maxPrice = maxPrice;
  if (when) query.when = when as NonNullable<ActivityQuery['when']>;
  if (q) query.q = q;
  if (category) query.category = category;
  if (from && until) { query.from = from; query.until = until; }
  const result = await searchActivities(query, url.searchParams.get('cursor'), services);
  trace.sources = result.sources;
  return new Response(JSON.stringify(result.body), { status: result.status, headers: { ...JSON_HEADERS, ...(result.retryAfter ? { 'retry-after': result.retryAfter } : {}) } });
}

// GET /v1/places/reverse: the neighbourhood and city for a coordinate (Geoapify).
async function placesReverse(url: URL, env: Env): Promise<Response> {
  const lat = coordinate(url, 'lat', 90);
  const lng = coordinate(url, 'lng', 180);
  if (lat === null || lng === null) {
    return errorResponse(400, 'bad_request', 'lat and lng are required numbers');
  }
  if (!env.GEOAPIFY_API_KEY) {
    return errorResponse(500, 'internal', 'The places provider is not configured');
  }

  const provider = new GeoapifyProvider({ apiKey: env.GEOAPIFY_API_KEY });
  try {
    const place = await provider.reverseNeighbourhood(
      { lat, lng },
      { now: new Date(), signal: AbortSignal.timeout(PROVIDER_BUDGET_MS) },
    );
    return json(place);
  } catch (error) {
    if (error instanceof ProviderError) {
      return errorResponse(502, 'internal', 'The places provider is unavailable');
    }
    throw error;
  }
}

function isLimitedRoute(pathname: string): boolean {
  return pathname === '/v1/activities' || pathname === '/v1/places/reverse' || /^\/v1\/activities\/[^/]+$/.test(pathname);
}

export default {
  async scheduled(controller: ScheduledController, env: Env): Promise<void> {
    if (controller.cron === '*/15 * * * *') {
      await runMonitor(env, new Date());
      return;
    }
    if (!env.VIATOR_API_KEY) throw new Error('Viator provider is not configured');
    await new ViatorProvider({ apiKey: env.VIATOR_API_KEY, store: env.CACHE }).refreshDestinations({
      now: new Date(), signal: AbortSignal.timeout(30000),
    });
  },
  async fetch(request: Request, env: Env, context: ExecutionContext): Promise<Response> {
    const started = Date.now();
    const trace: Trace = {};
    let status = 500;
    try {
      const response = await handle(request, env, context, trace);
      status = response.status;
      return response;
    } finally {
      // Exactly one line per request, also when the handler throws (logged as 500).
      console.log(JSON.stringify(buildLogRecord({
        method: request.method,
        pathname: new URL(request.url).pathname,
        status,
        durationMs: Date.now() - started,
        rateLimited: trace.rateLimited,
        sources: trace.sources,
      })));
    }
  },
} satisfies ExportedHandler<Env>;

async function handle(request: Request, env: Env, context: ExecutionContext, trace: Trace): Promise<Response> {
  const url = new URL(request.url);

  if (url.pathname.startsWith('/v1/')) {
    const config = updateConfig(env);
    const clientBuild = buildNumber(request.headers.get('X-App-Build'), Number.MAX_SAFE_INTEGER);
    if (clientBuild < config.minBuild) return updateRequired(env);
    if (url.pathname === '/v1/config') {
      if (request.method !== 'GET') return errorResponse(405, 'method_not_allowed', 'Use GET');
      return json(config);
    }
  }

  if (url.pathname === '/v1/health') {
    if (request.method !== 'GET') {
      return errorResponse(405, 'method_not_allowed', 'Use GET');
    }
    const keys: Record<ProviderId, string | undefined> = {
      viator: env.VIATOR_API_KEY,
      ticketmaster: env.TICKETMASTER_API_KEY,
      skiddle: env.SKIDDLE_API_KEY,
      geoapify: env.GEOAPIFY_API_KEY,
    };
    const ids = Object.keys(keys) as ProviderId[];
    const states = await readProviderState(env.CACHE ?? { get: async () => null }, ids, new Date());
    const providers = states.map((state) => ({
      id: state.id,
      status: !keys[state.id] ? 'off' : state.breaker === 'open' ? 'degraded' : 'ok',
      breaker: state.breaker,
      quota: state.quota,
    }));
    return json({ status: 'ok', version: env.API_VERSION, providers });
  }

  if (isLimitedRoute(url.pathname) && request.method === 'GET') {
    // The key is the caller's address. It is only passed to the limiter, never logged or returned.
    const verdict = await checkRateLimit(env.RATE_LIMIT_PUBLIC, request.headers.get('CF-Connecting-IP') || 'unknown');
    if (verdict === 'limited') {
      trace.rateLimited = true;
      return rateLimited();
    }
  }

  if (url.pathname === '/v1/places/reverse') {
    if (request.method !== 'GET') {
      return errorResponse(405, 'method_not_allowed', 'Use GET');
    }
    return placesReverse(url, env);
  }

  if (url.pathname === '/v1/activities' || /^\/v1\/activities\/[^/]+$/.test(url.pathname)) {
    if (request.method !== 'GET') return errorResponse(405, 'method_not_allowed', 'Use GET');
    return activityRoute(url, env, context, trace);
  }

  if (url.pathname === '/v1/me' || url.pathname.startsWith('/v1/me/')) {
    // Limit by address first, so a flood never reaches the token check.
    const ipVerdict = await checkRateLimit(env.RATE_LIMIT_PUBLIC, request.headers.get('CF-Connecting-IP') || 'unknown');
    if (ipVerdict === 'limited') {
      trace.rateLimited = true;
      return rateLimited();
    }
    // Every private route needs a valid sign-in first, whatever the method.
    const auth = await verifyBearer(request.headers.get('Authorization'), env.SUPABASE_URL);
    if (!auth.ok) {
      return auth.reason === 'not_configured'
        ? errorResponse(503, 'auth_not_configured', 'Sign-in checks are not configured')
        : errorResponse(401, 'unauthorized', 'Sign in to use this route');
    }
    // Then limit by verified account. The sub is only passed to the limiter.
    if ((await checkRateLimit(env.RATE_LIMIT_ACCOUNT, auth.sub)) === 'limited') {
      trace.rateLimited = true;
      return rateLimited();
    }
    if (url.pathname === '/v1/me') {
      if (request.method !== 'GET') return errorResponse(405, 'method_not_allowed', 'Use GET');
      // Never return the user id or email.
      return json({ signedIn: true });
    }
  }

  const planned = PLANNED.filter((route) => route.pattern.test(url.pathname));
  if (planned.length > 0) {
    if (planned.some((route) => route.method === request.method)) {
      return errorResponse(501, 'not_implemented', 'This route is part of v1 and is not built yet');
    }
    return errorResponse(405, 'method_not_allowed', `Method ${request.method} is not allowed here`);
  }

  return errorResponse(404, 'not_found', 'No such route');
}
