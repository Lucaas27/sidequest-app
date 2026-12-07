import type { ErrorBody } from './types';

export interface Env {
  CACHE: KVNamespace;
  DB: D1Database;
  API_VERSION: string;
}

const JSON_HEADERS = { 'content-type': 'application/json; charset=utf-8' };

// Routes that belong to v1 but whose jobs have not landed yet.
const PLANNED: ReadonlyArray<{ method: string; pattern: RegExp }> = [
  { method: 'GET', pattern: /^\/v1\/activities$/ },
  { method: 'GET', pattern: /^\/v1\/activities\/[^/]+$/ },
  { method: 'GET', pattern: /^\/v1\/places\/reverse$/ },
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

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (url.pathname === '/v1/health') {
      if (request.method !== 'GET') {
        return errorResponse(405, 'method_not_allowed', 'Use GET');
      }
      return json({ status: 'ok', version: env.API_VERSION, providers: [] });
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
