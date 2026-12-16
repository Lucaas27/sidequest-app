import { describe, expect, it } from 'vitest';
import worker from '../src/index';
import type { RateLimiter } from '../src/ratelimit';
import { checkRateLimit } from '../src/ratelimit';
import { validateAgainstContract } from './support/contract';

const ctx = { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext;
const deny: RateLimiter = { limit: async () => ({ success: false }) };
const allow: RateLimiter = { limit: async () => ({ success: true }) };
const boom: RateLimiter = { limit: async () => { throw new Error('down'); } };

function call(path: string, limiter?: RateLimiter, headers: Record<string, string> = {}) {
  const env = { API_VERSION: 't', ...(limiter ? { RATE_LIMIT_PUBLIC: limiter } : {}) } as never;
  return worker.fetch(new Request(`https://example.test${path}`, { headers }), env, ctx);
}

const LIMITED = ['/v1/activities?lat=1&lng=1', '/v1/activities/tm:abc', '/v1/places/reverse?lat=1&lng=1'];

describe('public rate limit', () => {
  it.each(LIMITED)('answers 429 with Retry-After on %s', async (path) => {
    const response = await call(path, deny);
    expect(response.status).toBe(429);
    expect(response.headers.get('retry-after')).toBe('60');
    const body: unknown = await response.json();
    expect(validateAgainstContract('Error', body)).toEqual([]);
    expect(body).toEqual({ error: { code: 'rate_limited', message: 'Too many requests; try again shortly' } });
  });

  it('passes allowed requests through', async () => {
    const response = await call('/v1/places/reverse?lat=1&lng=1', allow);
    expect(response.status).not.toBe(429);
  });

  it.each([undefined, boom])('passes through with a missing or throwing limiter', async (limiter) => {
    for (const path of LIMITED) expect((await call(path, limiter)).status).not.toBe(429);
  });

  it('never limits health and config', async () => {
    expect((await call('/v1/health', deny)).status).toBe(200);
    expect((await call('/v1/config', deny)).status).toBe(200);
  });

  it('keys on CF-Connecting-IP, falls back to unknown, and never returns the key', async () => {
    const keys: string[] = [];
    const spy: RateLimiter = { limit: async ({ key }) => { keys.push(key); return { success: false }; } };
    const withIp = await call(LIMITED[0]!, spy, { 'CF-Connecting-IP': '203.0.113.9' });
    await call(LIMITED[0]!, spy);
    expect(keys).toEqual(['203.0.113.9', 'unknown']);
    expect(JSON.stringify([...withIp.headers]) + (await withIp.text())).not.toContain('203.0.113.9');
  });

  it('checkRateLimit maps results', async () => {
    expect(await checkRateLimit(allow, 'k')).toBe('allowed');
    expect(await checkRateLimit(deny, 'k')).toBe('limited');
    expect(await checkRateLimit(boom, 'k')).toBe('allowed');
    expect(await checkRateLimit(undefined, 'k')).toBe('allowed');
  });
});
