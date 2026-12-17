import { afterEach, describe, expect, it, vi } from 'vitest';
import worker from '../src/index';
import { ViatorProvider } from '../src/providers/viator';
import { runMonitor } from '../src/monitor';

const NOW = new Date('2026-12-17T12:00:00Z');
const DAY = '2026-12-17';
const HOOK = 'https://hooks.example.test/secret-path';
const minutesAgo = (m: number) => new Date(NOW.getTime() - m * 60_000).toISOString();

function fakeKv(initial: Record<string, string> = {}) {
  const data = new Map(Object.entries(initial));
  const ttls = new Map<string, number | undefined>();
  const kv = {
    get: async (k: string) => data.get(k) ?? null,
    put: async (k: string, v: string, o?: { expirationTtl?: number }) => { data.set(k, v); ttls.set(k, o?.expirationTtl); },
    delete: async (k: string) => { data.delete(k); },
  };
  return { kv: kv as unknown as KVNamespace, data, ttls };
}

const fakeFetch = (status = 200) => vi.fn(async (_url: string | URL | Request, _init?: RequestInit) => new Response('', { status }));
const env = (kv: KVNamespace, extra: Record<string, string> = {}) => ({ CACHE: kv, ALERT_WEBHOOK_URL: HOOK, SKIDDLE_API_KEY: 'k', ...extra });

afterEach(() => vi.restoreAllMocks());

describe('monitor', () => {
  it('alerts at 30 minutes degraded, not at 29', async () => {
    const f = fakeFetch();
    await runMonitor(env(fakeKv({ 'activity:degraded:skiddle': minutesAgo(29) }).kv), NOW, f as unknown as typeof fetch);
    expect(f).not.toHaveBeenCalled();
    const s = fakeKv({ 'activity:degraded:skiddle': minutesAgo(30) });
    await runMonitor(env(s.kv), NOW, f as unknown as typeof fetch);
    expect(f).toHaveBeenCalledTimes(1);
    const body = JSON.parse(String(f.mock.calls[0]?.[1]?.body));
    expect(body.text).toContain('skiddle');
    expect(body.content).toBe(body.text);
    expect(s.ttls.get('monitor:alerted:skiddle:degraded')).toBe(3600);
  });

  it('alerts above 80% quota, not at 80%', async () => {
    const f = fakeFetch();
    const { ACTIVITY_CONFIG } = await import('../src/activities');
    const l = ACTIVITY_CONFIG.dailyLimits.skiddle;
    await runMonitor(env(fakeKv({ [`activity:quota:skiddle:${DAY}`]: String(l * 0.8) }).kv), NOW, f as unknown as typeof fetch);
    expect(f).not.toHaveBeenCalled();
    await runMonitor(env(fakeKv({ [`activity:quota:skiddle:${DAY}`]: String(Math.floor(l * 0.8) + 1) }).kv), NOW, f as unknown as typeof fetch);
    expect(f).toHaveBeenCalledTimes(1);
  });

  it('does not post again within the hour, and posts after the key expires', async () => {
    const f = fakeFetch();
    const s = fakeKv({ 'activity:degraded:skiddle': minutesAgo(45) });
    await runMonitor(env(s.kv), NOW, f as unknown as typeof fetch);
    await runMonitor(env(s.kv), new Date(NOW.getTime() + 900_000), f as unknown as typeof fetch);
    expect(f).toHaveBeenCalledTimes(1);
    s.data.delete('monitor:alerted:skiddle:degraded');
    await runMonitor(env(s.kv), new Date(NOW.getTime() + 3_600_000), f as unknown as typeof fetch);
    expect(f).toHaveBeenCalledTimes(2);
  });

  it('skips providers without a key', async () => {
    const f = fakeFetch();
    await runMonitor(env(fakeKv({ 'activity:degraded:viator': minutesAgo(60) }).kv), NOW, f as unknown as typeof fetch);
    expect(f).not.toHaveBeenCalled();
  });

  it('sends nothing without a webhook URL', async () => {
    const log = vi.spyOn(console, 'log').mockImplementation(() => {});
    const f = fakeFetch();
    await runMonitor({ CACHE: fakeKv({ 'activity:degraded:skiddle': minutesAgo(60) }).kv, SKIDDLE_API_KEY: 'k' }, NOW, f as unknown as typeof fetch);
    expect(f).not.toHaveBeenCalled();
    expect(log).toHaveBeenCalledWith('alerts not configured');
  });

  it('survives a failing webhook, keeps no marker and never logs the URL', async () => {
    const log = vi.spyOn(console, 'log').mockImplementation(() => {});
    const s = fakeKv({ 'activity:degraded:skiddle': minutesAgo(60) });
    await runMonitor(env(s.kv), NOW, fakeFetch(500) as unknown as typeof fetch);
    await runMonitor(env(s.kv), NOW, vi.fn(async () => { throw new Error(HOOK); }) as unknown as typeof fetch);
    expect(s.data.has('monitor:alerted:skiddle:degraded')).toBe(false);
    expect(JSON.stringify(log.mock.calls)).not.toContain('secret-path');
    expect(JSON.stringify(log.mock.calls)).toContain('500');
  });
});

describe('scheduled()', () => {
  it('the daily cron still refreshes Viator', async () => {
    const refresh = vi.spyOn(ViatorProvider.prototype, 'refreshDestinations').mockResolvedValue(0);
    await worker.scheduled({ cron: '0 3 * * *' } as ScheduledController, { CACHE: fakeKv().kv, VIATOR_API_KEY: 'k' } as never);
    expect(refresh).toHaveBeenCalledTimes(1);
  });

  it('the monitor cron does not throw without a Viator key', async () => {
    vi.spyOn(console, 'log').mockImplementation(() => {});
    const refresh = vi.spyOn(ViatorProvider.prototype, 'refreshDestinations');
    await worker.scheduled({ cron: '*/15 * * * *' } as ScheduledController, { CACHE: fakeKv().kv } as never);
    expect(refresh).not.toHaveBeenCalled();
  });
});
