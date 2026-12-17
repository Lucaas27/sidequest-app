import type { ActivityDetail, ActivityQuery, ActivitySummary, ProviderId, SourceStatus } from './types';
import type { ActivityProvider } from './providers/adapter';
import { geohash } from './providers/geohash';
import { queryWindow } from './providers/dates';
import { dedupeEvents } from './providers/dedupe';
import { distanceMetres } from './providers/normalize';
import { matchesMoodTitle, ticketmasterSegmentsFor } from './providers/moods';

export const ACTIVITY_CONFIG = {
  providerBudgetMs: 2500,
  pageSize: 20,
  cacheTtlSeconds: { viator: 21600, ticketmaster: 3600, skiddle: 3600, geoapify: 21600 },
  detailTtlSeconds: 3600,
  staleSeconds: 86400,
  circuitFailures: 5,
  circuitSeconds: 300,
  dailyLimits: { viator: 1000, ticketmaster: 5000, skiddle: 1000, geoapify: 1000 },
} as const;

interface Store {
  get(key: string): Promise<string | null>;
  put(key: string, value: string, options?: { expirationTtl: number }): Promise<void>;
  delete(key: string): Promise<void>;
}
type Cached<T> = { value: T; expiresAt: number };
const pending = new Map<string, Promise<void>>();

export interface ActivityServices {
  store: Store;
  providers: readonly ActivityProvider[];
  now?: Date;
  defer?: (task: Promise<unknown>) => void;
}

function keyFor(provider: ProviderId, query: ActivityQuery, now: Date): string {
  const window = queryWindow(query, now);
  return `activity:search:${provider}:${geohash(query.lat, query.lng, 5)}:${(query.from ?? window.from.toISOString().slice(0, 10))}:${(query.until ?? window.to.toISOString().slice(0, 10))}:${query.radiusMi ?? ''}:${query.maxPrice ?? ''}:${[...query.moods].sort().join(',')}:${encodeURIComponent(query.q?.trim().toLowerCase() ?? '')}`;
}

async function cached<T>(store: Store, key: string): Promise<Cached<T> | null> {
  const raw = await store.get(key);
  if (!raw) return null;
  try { return JSON.parse(raw) as Cached<T>; } catch { return null; }
}

async function save<T>(store: Store, key: string, value: T, ttl: number, now: Date): Promise<void> {
  await store.put(key, JSON.stringify({ value, expiresAt: now.getTime() + ttl * 1000 }), {
    expirationTtl: ttl + ACTIVITY_CONFIG.staleSeconds,
  });
}

async function allowed(store: Store, id: ProviderId, now: Date): Promise<boolean> {
  const circuit = Number(await store.get(`activity:circuit:${id}`) ?? 0);
  if (circuit > now.getTime()) return false;
  const day = now.toISOString().slice(0, 10);
  const quotaKey = `activity:quota:${id}:${day}`;
  const count = Number(await store.get(quotaKey) ?? 0);
  if (count >= ACTIVITY_CONFIG.dailyLimits[id]) return false;
  await store.put(quotaKey, String(count + 1), { expirationTtl: 172800 });
  return true;
}

async function succeeded(store: Store, id: ProviderId): Promise<void> {
  await store.put(`activity:failures:${id}`, '0', { expirationTtl: 600 });
  // Write only on a change: clear the marker when it is there.
  if (await store.get(`activity:degraded:${id}`) !== null) await store.delete(`activity:degraded:${id}`);
}

async function failed(store: Store, id: ProviderId, now: Date): Promise<void> {
  const key = `activity:failures:${id}`;
  const count = Number(await store.get(key) ?? 0) + 1;
  await store.put(key, String(count), { expirationTtl: 600 });
  // Remember when the trouble started; keep the first time.
  if (await store.get(`activity:degraded:${id}`) === null) await store.put(`activity:degraded:${id}`, now.toISOString());
  if (count >= ACTIVITY_CONFIG.circuitFailures) {
    await store.put(`activity:circuit:${id}`, String(now.getTime() + ACTIVITY_CONFIG.circuitSeconds * 1000), { expirationTtl: ACTIVITY_CONFIG.circuitSeconds });
  }
}

export interface ProviderState {
  id: ProviderId;
  breaker: 'open' | 'closed';
  degradedSince: string | null;
  quota: { used: number; limit: number };
}

// Read-only view of the breaker, failure start time and today's request count (UTC day).
export async function readProviderState(store: Pick<Store, 'get'>, ids: readonly ProviderId[], now: Date): Promise<ProviderState[]> {
  const day = now.toISOString().slice(0, 10);
  return Promise.all(ids.map(async (id) => {
    const [circuit, since, used] = await Promise.all([
      store.get(`activity:circuit:${id}`),
      store.get(`activity:degraded:${id}`),
      store.get(`activity:quota:${id}:${day}`),
    ]);
    const sinceTime = since === null ? NaN : new Date(since).getTime();
    return {
      id,
      breaker: Number(circuit ?? 0) > now.getTime() ? 'open' as const : 'closed' as const,
      degradedSince: Number.isNaN(sinceTime) ? null : new Date(sinceTime).toISOString(),
      quota: { used: Number(used ?? 0) || 0, limit: ACTIVITY_CONFIG.dailyLimits[id] },
    };
  }));
}

async function call<T>(provider: ActivityProvider, work: (signal: AbortSignal) => Promise<T>): Promise<T> {
  const controller = new AbortController();
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    return await Promise.race([
      work(controller.signal),
      new Promise<never>((_, reject) => {
        timer = setTimeout(() => { controller.abort(); reject(new Error(`${provider.id} timed out`)); }, ACTIVITY_CONFIG.providerBudgetMs);
      }),
    ]);
  } finally { if (timer !== undefined) clearTimeout(timer); }
}

async function searchOne(provider: ActivityProvider, query: ActivityQuery, services: ActivityServices, now: Date): Promise<{ items: ActivitySummary[]; status: SourceStatus; usable: boolean }> {
  const { store } = services;
  const key = keyFor(provider.id, query, now);
  const hit = await cached<ActivitySummary[]>(store, key);
  if (hit && hit.expiresAt > now.getTime()) return { items: hit.value, status: 'cached', usable: true };
  if (hit && pending.has(key)) return { items: hit.value, status: 'cached', usable: true };
  // Reserve the key before the first await so concurrent stale requests share a refresh.
  if (hit) pending.set(key, Promise.resolve());
  const permitted = await allowed(store, provider.id, now);
  if (!permitted) {
    if (hit) pending.delete(key);
    return { items: hit?.value ?? [], status: 'off', usable: !!hit };
  }

  const refresh = async () => {
    try {
      const items = await call(provider, (signal) => provider.search(query, { now, signal }));
      await save(store, key, items, ACTIVITY_CONFIG.cacheTtlSeconds[provider.id], now);
      await succeeded(store, provider.id);
      return items;
    } catch {
      await failed(store, provider.id, now);
      return null;
    }
  };
  if (hit) {
    const task = refresh().then(() => { pending.delete(key); });
    pending.set(key, task);
    services.defer?.(task);
    return { items: hit.value, status: 'cached', usable: true };
  }
  const items = await refresh();
  return items === null ? { items: [], status: 'degraded', usable: false } : { items, status: 'ok', usable: true };
}

function rank(items: ActivitySummary[], query: ActivityQuery): ActivitySummary[] {
  const point = { lat: query.lat, lng: query.lng };
  const distance = (item: ActivitySummary) => item.coordinates ? distanceMetres(point, item.coordinates) : Infinity;
  return items.sort((a, b) => distance(a) - distance(b) ||
    (b.rating ?? -1) - (a.rating ?? -1) ||
    (a.kind === 'event' ? Date.parse(a.startsAt ?? '') || Infinity : Infinity) -
    (b.kind === 'event' ? Date.parse(b.startsAt ?? '') || Infinity : Infinity) || a.id.localeCompare(b.id));
}

function cursorOf(offset: number, key: string): string {
  return btoa(JSON.stringify({ offset, key }));
}

function offsetOf(cursor: string | null, key: string): number | null {
  if (!cursor) return 0;
  try {
    const parsed = JSON.parse(atob(cursor)) as { offset: number; key: string };
    return parsed.key === key && Number.isSafeInteger(parsed.offset) && parsed.offset >= 0 ? parsed.offset : null;
  } catch { return null; }
}

export async function searchActivities(query: ActivityQuery, cursor: string | null, services: ActivityServices): Promise<{ status: number; body: unknown; retryAfter?: string; sources?: Record<string, SourceStatus> }> {
  const now = services.now ?? new Date();
  const pageKey = JSON.stringify([geohash(query.lat, query.lng, 5), query.radiusMi, query.when, query.from, query.until, query.maxPrice, [...query.moods].sort(), query.q?.trim().toLowerCase(), query.category]);
  const offset = offsetOf(cursor, pageKey);
  if (offset === null) return { status: 400, body: { error: { code: 'bad_request', message: 'Invalid cursor for this query' } } };
  const results = await Promise.all(services.providers.map((provider) => searchOne(provider, query, services, now)));
  const sources: Record<string, SourceStatus> = { viator: 'off', ticketmaster: 'off', skiddle: 'off', geoapify: 'off' };
  services.providers.forEach((provider, index) => { sources[provider.id] = results[index]!.status; });
  if (!results.some((result) => result.usable)) return { status: 503, body: { error: { code: 'internal', message: 'Activity providers unavailable; retry shortly' } }, retryAfter: '60', sources };
  const q = query.q?.trim().toLowerCase();
  const items = rank(dedupeEvents(results.flatMap((result) => result.items))
    .filter((item) => !q || item.title.toLowerCase().includes(q) || item.category?.toLowerCase().includes(q))
    .filter((item) => query.radiusMi === undefined || !item.coordinates || distanceMetres({ lat: query.lat, lng: query.lng }, item.coordinates) <= query.radiusMi * 1609.344)
    .filter((item) => query.maxPrice === undefined || item.price.kind !== 'range' || item.price.from === null || item.price.currency !== 'GBP' || item.price.from <= query.maxPrice)
    .filter((item) => query.moods.length === 0 || item.source === 'geoapify' ||
      (item.source === 'ticketmaster' && ticketmasterSegmentsFor(query.moods).length > 0) ||
      matchesMoodTitle(query.moods, item.title, item.category))
    .filter((item) => !query.category || matchesMoodTitle([query.category], item.title, item.category)), query);
  const page = items.slice(offset, offset + ACTIVITY_CONFIG.pageSize);
  return { status: 200, sources, body: { items: page, sources, cursor: offset + page.length < items.length ? cursorOf(offset + page.length, pageKey) : null,
    attribution: items.some((item) => item.source === 'geoapify') ? ['© OpenStreetMap contributors'] : [] } };
}

export async function getActivity(id: string, services: ActivityServices): Promise<{ status: number; body: unknown; retryAfter?: string }> {
  const now = services.now ?? new Date();
  const provider = services.providers.find((candidate) => id.startsWith(candidate.id === 'ticketmaster' ? 'tm:' : candidate.id === 'geoapify' ? 'place:geoapify:' : `${candidate.id}:`));
  if (!provider) return { status: 404, body: { error: { code: 'not_found', message: 'Unknown activity' } } };
  const key = `activity:detail:${id}`;
  const hit = await cached<ActivityDetail>(services.store, key);
  if (hit && hit.expiresAt > now.getTime()) return { status: 200, body: hit.value };
  if (provider.detailSupported === false) {
    // Not a removal: this provider has no lookup by id, so nothing is known.
    // A valid saved detail is still served above, before this answer.
    return { status: 501, body: { error: { code: 'not_implemented', message: 'This provider cannot re-check one activity' } } };
  }
  if (!await allowed(services.store, provider.id, now)) {
    return hit ? { status: 200, body: hit.value } : { status: 503, body: { error: { code: 'internal', message: 'Activity provider unavailable; retry shortly' } }, retryAfter: '60' };
  }
  try {
    const detail = await call(provider, (signal) => provider.detail(id, { now, signal }));
    await succeeded(services.store, provider.id);
    if (!detail) return { status: 404, body: { error: { code: 'not_found', message: 'Unknown activity' } } };
    await save(services.store, key, detail, ACTIVITY_CONFIG.detailTtlSeconds, now);
    return { status: 200, body: detail };
  } catch {
    await failed(services.store, provider.id, now);
    return hit ? { status: 200, body: hit.value } : { status: 503, body: { error: { code: 'internal', message: 'Activity provider unavailable; retry shortly' } }, retryAfter: '60' };
  }
}
