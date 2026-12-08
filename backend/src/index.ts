import type { ActivityQuery, ErrorBody } from './types';
import { ViatorProvider } from './providers/viator';
import { GeoapifyProvider } from './providers/geoapify';
import { TicketmasterProvider } from './providers/ticketmaster';
import { SkiddleProvider } from './providers/skiddle';
import { ProviderError } from './providers/adapter';
import type { ActivityProvider } from './providers/adapter';
import { newTrace, providerHealth, requestLogLine, routeLabel, runHealthCheck } from './monitoring';
import { getActivity, searchActivities } from './activities';

export interface Env {
  CACHE: KVNamespace;
  DB: D1Database;
  API_VERSION: string;
  // Worker secret (`wrangler secret put GEOAPIFY_API_KEY`). Never in wrangler.toml.
  GEOAPIFY_API_KEY?: string;
  VIATOR_API_KEY?: string;
  TICKETMASTER_API_KEY?: string;
  SKIDDLE_API_KEY?: string;
  // Worker secret (`wrangler secret put ALERT_WEBHOOK_URL`): where alerts are posted.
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

async function activityRoute(url: URL, env: Env, context: ExecutionContext, trace: ReturnType<typeof newTrace>): Promise<Response> {
  const providers = activityProviders(env);
  const services = { store: env.CACHE, providers, defer: (task: Promise<unknown>) => context.waitUntil(task), trace };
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
  if (lat === null || lng === null || radiusMi === null || maxPrice === null || (when && !['tonight', 'tomorrow', 'weekend'].includes(when)) || (q && q.length > 200)) {
    return errorResponse(400, 'bad_request', 'Invalid activity search filters');
  }
  const query: ActivityQuery = { lat, lng, moods: (url.searchParams.get('moods') ?? '').split(',').map((mood) => mood.trim().toLowerCase()).filter(Boolean) };
  if (radiusMi !== undefined) query.radiusMi = radiusMi;
  if (maxPrice !== undefined) query.maxPrice = maxPrice;
  if (when) query.when = when as NonNullable<ActivityQuery['when']>;
  if (q) query.q = q;
  const result = await searchActivities(query, url.searchParams.get('cursor'), services);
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

const HEALTH_CRON = '*/15 * * * *';

async function route(request: Request, env: Env, context: ExecutionContext, trace: ReturnType<typeof newTrace>): Promise<Response> {
  return handle(request, env, context, trace);
}

export default {
  async scheduled(controller: ScheduledController, env: Env): Promise<void> {
    if (controller.cron === HEALTH_CRON) {
      await runHealthCheck(env);
      return;
    }
    if (!env.VIATOR_API_KEY) throw new Error('Viator provider is not configured');
    await new ViatorProvider({ apiKey: env.VIATOR_API_KEY, store: env.CACHE }).refreshDestinations({
      now: new Date(), signal: AbortSignal.timeout(30000),
    });
  },
  async fetch(request: Request, env: Env, context: ExecutionContext): Promise<Response> {
    const started = Date.now();
    const trace = newTrace();
    const requestId = crypto.randomUUID();
    let response: Response;
    try {
      response = await route(request, env, context, trace);
    } catch (error) {
      console.log(requestLogLine({ requestId, method: request.method, route: routeLabel(new URL(request.url).pathname), status: 500, ms: Date.now() - started, trace }));
      throw error;
    }
    console.log(requestLogLine({ requestId, method: request.method, route: routeLabel(new URL(request.url).pathname), status: response.status, ms: Date.now() - started, trace }));
    return response;
  },
} satisfies ExportedHandler<Env>;

async function handle(request: Request, env: Env, context: ExecutionContext, trace: ReturnType<typeof newTrace>): Promise<Response> {
    const url = new URL(request.url);

    if (url.pathname === '/v1/health') {
      if (request.method !== 'GET') {
        return errorResponse(405, 'method_not_allowed', 'Use GET');
      }
      return json({ status: 'ok', version: env.API_VERSION, providers: await providerHealth(env.CACHE, activityProviders(env).map((p) => p.id), new Date()) });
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

    const planned = PLANNED.filter((route) => route.pattern.test(url.pathname));
    if (planned.length > 0) {
      if (planned.some((route) => route.method === request.method)) {
        return errorResponse(501, 'not_implemented', 'This route is part of v1 and is not built yet');
      }
      return errorResponse(405, 'method_not_allowed', `Method ${request.method} is not allowed here`);
    }

    return errorResponse(404, 'not_found', 'No such route');
  
}
