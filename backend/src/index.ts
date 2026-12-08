import type { ErrorBody } from './types';
import { ViatorProvider } from './providers/viator';
import { GeoapifyProvider } from './providers/geoapify';
import { ProviderError } from './providers/adapter';

export interface Env {
  CACHE: KVNamespace;
  DB: D1Database;
  API_VERSION: string;
  // Worker secret (`wrangler secret put GEOAPIFY_API_KEY`). Never in wrangler.toml.
  GEOAPIFY_API_KEY?: string;
  VIATOR_API_KEY?: string;
}

const JSON_HEADERS = { 'content-type': 'application/json; charset=utf-8' };

// Budget for one provider call (see #89 for the aggregator's overall budget).
const PROVIDER_BUDGET_MS = 2500;

// Routes that belong to v1 but whose jobs have not landed yet.
const PLANNED: ReadonlyArray<{ method: string; pattern: RegExp }> = [
  { method: 'GET', pattern: /^\/v1\/activities$/ },
  { method: 'GET', pattern: /^\/v1\/activities\/[^/]+$/ },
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

export default {
  async scheduled(_controller: ScheduledController, env: Env): Promise<void> {
    if (!env.VIATOR_API_KEY) throw new Error('Viator provider is not configured');
    await new ViatorProvider({ apiKey: env.VIATOR_API_KEY, store: env.CACHE }).refreshDestinations({
      now: new Date(), signal: AbortSignal.timeout(30000),
    });
  },
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (url.pathname === '/v1/health') {
      if (request.method !== 'GET') {
        return errorResponse(405, 'method_not_allowed', 'Use GET');
      }
      return json({ status: 'ok', version: env.API_VERSION, providers: [] });
    }

    if (url.pathname === '/v1/places/reverse') {
      if (request.method !== 'GET') {
        return errorResponse(405, 'method_not_allowed', 'Use GET');
      }
      return placesReverse(url, env);
    }

    const planned = PLANNED.filter((route) => route.pattern.test(url.pathname));
    if (planned.length > 0) {
      if (planned.some((route) => route.method === request.method)) {
        return errorResponse(501, 'not_implemented', 'This route is part of v1 and is not built yet');
      }
      return errorResponse(405, 'method_not_allowed', `Method ${request.method} is not allowed here`);
    }

    return errorResponse(404, 'not_found', 'No such route');
  },
} satisfies ExportedHandler<Env>;
