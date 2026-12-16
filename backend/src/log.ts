// One privacy-safe log record per request. Pure: it only reads the fields below.
// It never receives the query string, headers, IP, tokens, user ids or coordinates.
import type { SourceStatus } from './types';

export interface LogInput {
  method: string;
  pathname: string;
  status: number;
  durationMs: number;
  rateLimited?: boolean | undefined;
  sources?: Record<string, SourceStatus> | undefined;
}

export interface LogRecord {
  method: string;
  route: string;
  status: number;
  durationMs: number;
  rateLimited: boolean;
  sources?: Record<string, SourceStatus>;
}

const KNOWN: ReadonlyArray<string> = [
  '/v1/health', '/v1/config', '/v1/me', '/v1/activities', '/v1/places/reverse',
  '/v1/me/saved', '/v1/me/preferences',
];
const METHODS = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS'];
const PROVIDERS = ['viator', 'ticketmaster', 'skiddle', 'geoapify'];
const STATUSES: ReadonlyArray<string> = ['ok', 'cached', 'degraded', 'off'];

// Maps a path to a fixed pattern. Anything not recognised becomes 'other',
// so a path never reaches the log as typed.
export function routePattern(pathname: string): string {
  if (KNOWN.includes(pathname)) return pathname;
  if (/^\/v1\/activities\/[^/]+$/.test(pathname)) return '/v1/activities/:id';
  if (/^\/v1\/me\/saved\/[^/]+$/.test(pathname)) return '/v1/me/saved/:id';
  if (/^\/v1\/me\/devices\/[^/]+$/.test(pathname)) return '/v1/me/devices/:id';
  return 'other';
}

export function buildLogRecord(input: LogInput): LogRecord {
  const record: LogRecord = {
    method: METHODS.includes(input.method) ? input.method : 'other',
    route: routePattern(input.pathname),
    status: input.status,
    durationMs: Math.max(0, Math.round(input.durationMs)),
    rateLimited: input.rateLimited === true,
  };
  if (input.sources) {
    // Copy only known provider names and known statuses.
    const sources: Record<string, SourceStatus> = {};
    for (const name of PROVIDERS) {
      const value = input.sources[name];
      if (value !== undefined && STATUSES.includes(value)) sources[name] = value;
    }
    record.sources = sources;
  }
  return record;
}
