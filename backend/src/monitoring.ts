import type { ProviderId } from './types';
import { ACTIVITY_CONFIG } from './activities';

interface Store {
  get(key: string): Promise<string | null>;
  put(key: string, value: string, options?: { expirationTtl: number }): Promise<void>;
  delete(key: string): Promise<void>;
}

export const PROVIDER_IDS: readonly ProviderId[] = ['viator', 'ticketmaster', 'skiddle', 'geoapify'];
export const DEGRADED_MINUTES = 30;
export const QUOTA_ALERT_RATIO = 0.8;
export const ALERT_REPEAT_MS = 60 * 60 * 1000;

export interface ProviderHealthEntry {
  id: ProviderId;
  status: 'ok' | 'degraded';
  breaker: 'closed' | 'open';
  quotaUsed: number;
  quotaLimit: number;
}

// Per-request trace filled in by the aggregator, then written as one log line.
export interface RequestTrace {
  providers: Partial<Record<ProviderId, { cache: 'hit' | 'stale' | 'miss' | 'skipped'; ms: number }>>;
}

export function newTrace(): RequestTrace {
  return { providers: {} };
}

// One structured line per request. Only the fields below are ever logged:
// no query string, coordinates, keys or tokens.
export function requestLogLine(input: { requestId: string; method: string; route: string; status: number; ms: number; trace?: RequestTrace }): string {
  const providers = input.trace?.providers ?? {};
  const called = Object.entries(providers).filter(([, p]) => p.cache === 'miss' || p.cache === 'stale').map(([id]) => id);
  return JSON.stringify({
    event: 'request',
    requestId: input.requestId,
    method: input.method,
    route: input.route,
    status: input.status,
    ms: input.ms,
    providersCalled: called,
    cacheHits: Object.entries(providers).filter(([, p]) => p.cache === 'hit').map(([id]) => id),
    providerMs: Object.fromEntries(Object.entries(providers).map(([id, p]) => [id, p.ms])),
  });
}

// Fixed route templates, so IDs in paths are never logged.
export function routeLabel(pathname: string): string {
  if (/^\/v1\/activities\/[^/]+$/.test(pathname)) return '/v1/activities/:id';
  if (/^\/v1\/(health|activities|places\/reverse)$/.test(pathname)) return pathname;
  return 'other';
}

export async function providerHealth(store: Pick<Store, 'get'>, ids: readonly ProviderId[], now: Date): Promise<ProviderHealthEntry[]> {
  const day = now.toISOString().slice(0, 10);
  return Promise.all(ids.map(async (id) => {
    const open = Number(await store.get(`activity:circuit:${id}`) ?? 0) > now.getTime();
    const used = Number(await store.get(`activity:quota:${id}:${day}`) ?? 0);
    return { id, status: open ? 'degraded' as const : 'ok' as const, breaker: open ? 'open' as const : 'closed' as const, quotaUsed: used, quotaLimit: ACTIVITY_CONFIG.dailyLimits[id] };
  }));
}

// Decide which alerts are due, and remember what was sent (one per hour per cause).
export async function dueAlerts(store: Store, health: readonly ProviderHealthEntry[], now: Date): Promise<string[]> {
  const messages: string[] = [];
  const throttled = async (key: string): Promise<boolean> => {
    const last = Number(await store.get(key) ?? 0);
    if (now.getTime() - last < ALERT_REPEAT_MS) return true;
    await store.put(key, String(now.getTime()), { expirationTtl: 7200 });
    return false;
  };
  for (const entry of health) {
    const sinceKey = `monitor:degradedSince:${entry.id}`;
    if (entry.status === 'degraded') {
      const since = Number(await store.get(sinceKey) ?? 0) || now.getTime();
      if (!await store.get(sinceKey)) await store.put(sinceKey, String(since), { expirationTtl: 86400 });
      if (now.getTime() - since >= DEGRADED_MINUTES * 60000 && !await throttled(`monitor:alerted:degraded:${entry.id}`)) {
        messages.push(`Provider ${entry.id} has been degraded for ${DEGRADED_MINUTES}+ minutes (breaker open).`);
      }
    } else {
      await store.delete(sinceKey);
    }
    if (entry.quotaUsed >= entry.quotaLimit * QUOTA_ALERT_RATIO && !await throttled(`monitor:alerted:quota:${entry.id}`)) {
      messages.push(`Provider ${entry.id} used ${entry.quotaUsed} of ${entry.quotaLimit} daily calls (${Math.round(entry.quotaUsed / entry.quotaLimit * 100)}%).`);
    }
  }
  return messages;
}

export async function runHealthCheck(env: { CACHE: KVNamespace; ALERT_WEBHOOK_URL?: string }, now = new Date(), post: typeof fetch = fetch): Promise<string[]> {
  const messages = await dueAlerts(env.CACHE, await providerHealth(env.CACHE, PROVIDER_IDS, now), now);
  if (messages.length > 0 && env.ALERT_WEBHOOK_URL) {
    await post(env.ALERT_WEBHOOK_URL, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ text: messages.join('\n') }) });
  }
  return messages;
}
