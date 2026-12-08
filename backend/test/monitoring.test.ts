import { describe, expect, it } from 'vitest';
import { ALERT_REPEAT_MS, dueAlerts, requestLogLine, routeLabel, type ProviderHealthEntry } from '../src/monitoring';

function memory() {
  const data = new Map<string, string>();
  return {
    get: async (k: string) => data.get(k) ?? null,
    put: async (k: string, v: string) => { data.set(k, v); },
    delete: async (k: string) => { data.delete(k); },
  };
}
const entry = (over: Partial<ProviderHealthEntry> = {}): ProviderHealthEntry => ({ id: 'viator', status: 'ok', breaker: 'closed', quotaUsed: 0, quotaLimit: 1000, ...over });
const t0 = new Date('2026-12-08T10:00:00Z');

describe('request log line', () => {
  it('has no secrets, coordinates or query string', () => {
    const line = requestLogLine({ requestId: 'req-1', method: 'GET', route: routeLabel('/v1/activities/viator:abc'), status: 200, ms: 12,
      trace: { providers: { viator: { cache: 'miss', ms: 7 }, geoapify: { cache: 'hit', ms: 1 } } } });
    const parsed = JSON.parse(line) as Record<string, unknown>;
    expect(parsed).toMatchObject({ route: '/v1/activities/:id', providersCalled: ['viator'], cacheHits: ['geoapify'], status: 200 });
    expect(line).not.toMatch(/lat|lng|51\.5|key|token|viator:abc/i);
  });
});

describe('quota alerts', () => {
  it('fires at 80% and not below', async () => {
    expect(await dueAlerts(memory(), [entry({ quotaUsed: 799 })], t0)).toEqual([]);
    expect(await dueAlerts(memory(), [entry({ quotaUsed: 800 })], t0)).toHaveLength(1);
  });
  it('does not repeat within an hour, then repeats', async () => {
    const store = memory();
    const high = [entry({ quotaUsed: 900 })];
    expect(await dueAlerts(store, high, t0)).toHaveLength(1);
    expect(await dueAlerts(store, high, new Date(t0.getTime() + 15 * 60000))).toEqual([]);
    expect(await dueAlerts(store, high, new Date(t0.getTime() + ALERT_REPEAT_MS))).toHaveLength(1);
  });
});

describe('degraded alerts', () => {
  it('waits 30 minutes of degradation', async () => {
    const store = memory();
    const bad = [entry({ status: 'degraded', breaker: 'open' })];
    expect(await dueAlerts(store, bad, t0)).toEqual([]);
    expect(await dueAlerts(store, bad, new Date(t0.getTime() + 15 * 60000))).toEqual([]);
    expect(await dueAlerts(store, bad, new Date(t0.getTime() + 30 * 60000))).toHaveLength(1);
  });
  it('resets when the provider recovers', async () => {
    const store = memory();
    await dueAlerts(store, [entry({ status: 'degraded', breaker: 'open' })], t0);
    await dueAlerts(store, [entry()], new Date(t0.getTime() + 15 * 60000));
    expect(await dueAlerts(store, [entry({ status: 'degraded', breaker: 'open' })], new Date(t0.getTime() + 35 * 60000))).toEqual([]);
  });
});
