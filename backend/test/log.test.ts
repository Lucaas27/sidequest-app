import { afterEach, describe, expect, it, vi } from 'vitest';
import worker from '../src/index';
import { buildLogRecord, routePattern } from '../src/log';

const ctx = { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext;

afterEach(() => { vi.restoreAllMocks(); vi.unstubAllGlobals(); });

describe('buildLogRecord', () => {
  it('keeps only the allowed fields', () => {
    const record = buildLogRecord({
      method: 'GET', pathname: '/v1/activities', status: 200, durationMs: 12.6, rateLimited: false,
      // Extra fields a careless caller might pass must not survive.
      ...({ lat: 51.5, lng: -0.1, q: 'jazz', token: 'abc', ip: '203.0.113.7', sub: 'user-1' } as object),
      sources: { viator: 'ok', skiddle: 'degraded', evil: 'secret' } as never,
    });
    expect(record).toEqual({ method: 'GET', route: '/v1/activities', status: 200, durationMs: 13, rateLimited: false, sources: { viator: 'ok', skiddle: 'degraded' } });
    expect(JSON.stringify(record)).not.toMatch(/51\.5|jazz|abc|203\.0|user-1|lat|lng/);
  });

  it('maps routes to patterns', () => {
    expect(routePattern('/v1/activities/tm:ABC123')).toBe('/v1/activities/:id');
    expect(routePattern('/v1/me/saved/xyz')).toBe('/v1/me/saved/:id');
    expect(routePattern('/v1/health')).toBe('/v1/health');
    expect(routePattern('/secret-token-path')).toBe('other');
    expect(routePattern('/v1/activities/a/b')).toBe('other');
  });
});

describe('request logging', () => {
  function spy() { return vi.spyOn(console, 'log').mockImplementation(() => {}); }

  it('logs exactly one line for a plain request', async () => {
    const log = spy();
    await worker.fetch(new Request('https://example.test/v1/health'), { API_VERSION: 't' } as never, ctx);
    expect(log).toHaveBeenCalledTimes(1);
    const line = JSON.parse(log.mock.calls[0]![0] as string);
    expect(line).toMatchObject({ method: 'GET', route: '/v1/health', status: 200, rateLimited: false });
    expect(typeof line.durationMs).toBe('number');
  });

  it('logs rateLimited and 429', async () => {
    const log = spy();
    const env = { API_VERSION: 't', RATE_LIMIT_PUBLIC: { limit: async () => ({ success: false }) } } as never;
    await worker.fetch(new Request('https://example.test/v1/activities?lat=1&lng=1'), env, ctx);
    expect(log).toHaveBeenCalledTimes(1);
    expect(JSON.parse(log.mock.calls[0]![0] as string)).toMatchObject({ status: 429, rateLimited: true });
  });

  it('logs unknown paths as other', async () => {
    const log = spy();
    await worker.fetch(new Request('https://example.test/some/secret'), { API_VERSION: 't' } as never, ctx);
    expect(JSON.parse(log.mock.calls[0]![0] as string)).toMatchObject({ route: 'other', status: 404 });
  });

  it('logs 500 once and rethrows when the handler throws', async () => {
    const log = spy();
    // A throwing KV makes the activity lookup throw.
    const env = { API_VERSION: 't', GEOAPIFY_API_KEY: 'k', get CACHE(): never { throw new Error('boom'); } } as never;
    await expect(worker.fetch(new Request('https://example.test/v1/activities?lat=1&lng=1'), env, ctx)).rejects.toThrow('boom');
    expect(log).toHaveBeenCalledTimes(1);
    expect(JSON.parse(log.mock.calls[0]![0] as string)).toMatchObject({ status: 500, route: '/v1/activities' });
  });

  it('a search with coordinates, words and a token leaves none of them in the line', async () => {
    const log = spy();
    vi.stubGlobal('fetch', async () => { throw new Error('offline'); });
    const env = { API_VERSION: 't', SKIDDLE_API_KEY: 'k', CACHE: { get: async () => null, put: async () => {} } } as never;
    await worker.fetch(new Request(
      'https://example.test/v1/activities?lat=51.5074&lng=-0.1278&q=secretjazz&moods=calm',
      { headers: { Authorization: 'Bearer top.secret.token', 'CF-Connecting-IP': '203.0.113.7', 'X-App-Build': '5' } },
    ), env, ctx);
    expect(log).toHaveBeenCalledTimes(1);
    const text = log.mock.calls[0]![0] as string;
    const line = JSON.parse(text);
    expect(line.route).toBe('/v1/activities');
    expect(line.status).toBe(503);
    expect(line.sources.viator).toBe('off');
    expect(line.sources.skiddle).not.toBe('off');
    for (const secret of ['51.5074', '-0.1278', 'secretjazz', 'calm', 'top.secret.token', 'Bearer', '203.0.113.7', 'lat', 'lng']) {
      expect(text).not.toContain(secret);
    }
  });
});
