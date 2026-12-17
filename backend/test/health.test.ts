import { env, SELF } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';
import { readProviderState } from '../src/activities';
import { validateAgainstContract } from './support/contract';

const IDS = ['viator', 'ticketmaster', 'skiddle', 'geoapify'] as const;

function fakeStore(initial: Record<string, string> = {}) {
  const data = new Map(Object.entries(initial));
  return { get: async (key: string) => data.get(key) ?? null };
}

describe('GET /v1/health', () => {
  it('lists every provider, off when its key is missing', async () => {
    const response = await SELF.fetch('https://example.test/v1/health');
    const body = await response.json() as { status: string; version: string; providers: { id: string; status: string; breaker: string; quota: { used: number; limit: number } }[] };

    expect(response.status).toBe(200);
    expect(response.headers.get('content-type')).toContain('application/json');
    expect(body.status).toBe('ok');
    expect(body.version).toBe('1.0.0-test');
    expect(body.providers.map((p) => p.id)).toEqual([...IDS]);
    for (const p of body.providers) {
      expect(p.breaker).toBe('closed');
      expect(p.quota.used).toBe(0);
      expect(p.quota.limit).toBeGreaterThan(0);
    }
  });

  it('matches the Health schema in openapi.yaml and shows no keys', async () => {
    const response = await SELF.fetch('https://example.test/v1/health');
    const text = await response.text();

    expect(validateAgainstContract('Health', JSON.parse(text))).toEqual([]);
    expect(text).not.toMatch(/key/i);
  });
});

describe('readProviderState', () => {
  const now = new Date('2026-12-16T10:00:00Z');

  it('shows an open breaker, the failure start and today quota', async () => {
    const store = fakeStore({
      'activity:circuit:skiddle': String(now.getTime() + 60_000),
      'activity:degraded:skiddle': '2026-12-16T09:40:00.000Z',
      'activity:quota:skiddle:2026-12-16': '42',
      'activity:quota:viator:2026-12-15': '900',
    });
    const state = await readProviderState(store, IDS, now);
    const skiddle = state.find((s) => s.id === 'skiddle');

    expect(skiddle).toEqual({ id: 'skiddle', breaker: 'open', degradedSince: '2026-12-16T09:40:00.000Z', quota: { used: 42, limit: 1000 } });
    expect(state.find((s) => s.id === 'viator')).toEqual({ id: 'viator', breaker: 'closed', degradedSince: null, quota: { used: 0, limit: 1000 } });
  });

  it('treats an expired breaker as closed', async () => {
    const state = await readProviderState(fakeStore({ 'activity:circuit:viator': String(now.getTime() - 1) }), ['viator'], now);
    expect(state[0]?.breaker).toBe('closed');
  });
});

describe('health with a key set', () => {
  it('reports degraded when the breaker is open and ok otherwise', async () => {
    const testEnv = { ...env, SKIDDLE_API_KEY: 'k', VIATOR_API_KEY: 'k' } as typeof env;
    await env.CACHE.put('activity:circuit:skiddle', String(Date.now() + 60_000));
    const { default: worker } = await import('../src/index');
    const response = await worker.fetch(new Request('https://example.test/v1/health'), testEnv, { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext);
    const body = await response.json() as { providers: { id: string; status: string }[] };
    const by = Object.fromEntries(body.providers.map((p) => [p.id, p.status]));

    expect(by).toEqual({ viator: 'ok', ticketmaster: 'off', skiddle: 'degraded', geoapify: 'off' });
    await env.CACHE.delete('activity:circuit:skiddle');
  });
});
