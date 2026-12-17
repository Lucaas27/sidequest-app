import { describe, expect, it, vi } from 'vitest';
import { ACTIVITY_CONFIG, getActivity, searchActivities } from '../src/activities';
import type { ActivityProvider } from '../src/providers/adapter';
import type { ActivityDetail, ActivityQuery, ActivitySummary, ProviderId } from '../src/types';
import { eventFixture, experienceFixture } from './fixtures/activities';
import { validateAgainstContract } from './support/contract';

const query: ActivityQuery = { lat: 51.5074, lng: -0.1278, moods: [] };
const now = new Date('2026-12-08T12:00:00Z');

function store() {
  const data = new Map<string, string>();
  return {
    data,
    get: async (key: string) => data.get(key) ?? null,
    put: async (key: string, value: string) => { data.set(key, value); },
    delete: async (key: string) => { data.delete(key); },
  };
}

function provider(id: ProviderId, items: ActivitySummary[] = [], detail: ActivityDetail | null = null): ActivityProvider & { search: ReturnType<typeof vi.fn>; detail: ReturnType<typeof vi.fn> } {
  return { id, search: vi.fn(async () => items), detail: vi.fn(async () => detail) };
}

function summaryOf(detail: ActivityDetail): ActivitySummary {
  const { description: _d, durationMinutes: _m, groupSize: _g, skillLevel: _s, inclusions: _i, rating: _r, reviewCount: _c, hostName: _h, timeSlots: _t, photos: _p, ...summary } = detail;
  return summary;
}

describe('activities aggregator', () => {
  it('approximates moods from titles when providers cannot filter types', async () => {
    const base = summaryOf(experienceFixture);
    const p = provider('viator', [
      { ...base, id: 'viator:art', title: 'Pottery workshop', category: null },
      { ...base, id: 'viator:food', title: 'Coffee tasting', category: null },
      { ...base, id: 'viator:other', title: 'Airport transfer', category: null },
    ]);
    const result = await searchActivities({ ...query, moods: ['Creative', 'Food & coffee'] }, null, { store: store(), providers: [p], now });
    expect((result.body as { items: ActivitySummary[] }).items.map((item) => item.id).sort()).toEqual(['viator:art', 'viator:food']);
  });

  it('applies a category independently of the selected moods', async () => {
    const base = summaryOf(experienceFixture);
    const p = provider('viator', [
      { ...base, id: 'viator:art', title: 'Art workshop', category: null },
      { ...base, id: 'viator:coffee', title: 'Coffee tasting', category: null },
    ]);
    const result = await searchActivities({ ...query, moods: ['Creative', 'Food & coffee'], category: 'Creative' }, null, { store: store(), providers: [p], now });
    expect((result.body as { items: ActivitySummary[] }).items.map((item) => item.id)).toEqual(['viator:art']);
  });

  it('enforces known price and distance when a provider does not', async () => {
    const base = summaryOf(eventFixture);
    const p = provider('skiddle', [
      { ...base, id: 'skiddle:near', coordinates: { lat: query.lat, lng: query.lng }, price: { kind: 'free', from: 0, to: 0, currency: 'GBP' } },
      { ...base, id: 'skiddle:far', coordinates: { lat: query.lat + 1, lng: query.lng }, price: { kind: 'free', from: 0, to: 0, currency: 'GBP' } },
      { ...base, id: 'skiddle:expensive', coordinates: { lat: query.lat, lng: query.lng }, price: { kind: 'range', from: 50, to: null, currency: 'GBP' } },
    ]);
    const result = await searchActivities({ ...query, radiusMi: 2, maxPrice: 20 }, null, { store: store(), providers: [p], now });
    expect((result.body as { items: ActivitySummary[] }).items.map((item) => item.id)).toEqual(['skiddle:near']);
  });
  it('returns successful sources when another times out', async () => {
    vi.useFakeTimers();
    try {
      const slow = provider('skiddle');
      slow.search.mockImplementation(() => new Promise(() => {}));
      const fast = provider('ticketmaster', [summaryOf(eventFixture)]);
      const task = searchActivities(query, null, { store: store(), providers: [slow, fast], now });
      await vi.advanceTimersByTimeAsync(ACTIVITY_CONFIG.providerBudgetMs);
      const result = await task;
      expect(result.status).toBe(200);
      expect(result.body).toMatchObject({ sources: { skiddle: 'degraded', ticketmaster: 'ok' }, items: [{ id: eventFixture.id }] });
      expect(validateAgainstContract('ActivityPage', result.body)).toEqual([]);
    } finally { vi.useRealTimers(); }
  });

  it('serves cache after failures and gives a retry hint without cache', async () => {
    const kv = store();
    const p = provider('ticketmaster', [summaryOf(eventFixture)]);
    const first = await searchActivities(query, null, { store: kv, providers: [p], now });
    expect(first.status).toBe(200);
    const broken = provider('ticketmaster');
    broken.search.mockRejectedValue(new Error('offline'));
    const later = new Date(now.getTime() + 4000_000);
    const pending: Promise<unknown>[] = [];
    const stale = await searchActivities(query, null, { store: kv, providers: [broken], now: later, defer: (task) => { pending.push(task); } });
    expect(stale.body).toMatchObject({ sources: { ticketmaster: 'cached' }, items: [{ id: eventFixture.id }] });
    await Promise.all(pending);
    const empty = await searchActivities(query, null, { store: store(), providers: [broken], now });
    expect(empty.status).toBe(503);
    expect(empty.retryAfter).toBe('60');
    expect(validateAgainstContract('Error', empty.body)).toEqual([]);
  });

  it('uses fresh cache and refreshes stale cache only once', async () => {
    const kv = store();
    const p = provider('viator', [summaryOf(experienceFixture)]);
    await searchActivities(query, null, { store: kv, providers: [p], now });
    await searchActivities(query, null, { store: kv, providers: [p], now });
    expect(p.search).toHaveBeenCalledTimes(1);
    const later = new Date(now.getTime() + 22_000_000);
    const tasks: Promise<unknown>[] = [];
    await Promise.all([1, 2].map(() => searchActivities(query, null, { store: kv, providers: [p], now: later, defer: (task) => { tasks.push(task); } })));
    await Promise.all(tasks);
    expect(p.search).toHaveBeenCalledTimes(2);
  });

  it('does not call a provider when its daily quota is reached', async () => {
    const kv = store();
    kv.data.set('activity:quota:viator:2026-12-08', String(ACTIVITY_CONFIG.dailyLimits.viator));
    const p = provider('viator', [summaryOf(experienceFixture)]);
    const result = await searchActivities(query, null, { store: kv, providers: [p], now });
    expect(result.status).toBe(503);
    expect(p.search).not.toHaveBeenCalled();
  });

  it('routes detail by prefix and caches it', async () => {
    const kv = store();
    const event = provider('ticketmaster', [], eventFixture);
    const experience = provider('viator', [], experienceFixture);
    const services = { store: kv, providers: [experience, event], now };
    const first = await getActivity(eventFixture.id, services);
    expect(first.status).toBe(200);
    expect(validateAgainstContract('ActivityDetail', first.body)).toEqual([]);
    await getActivity(eventFixture.id, services);
    expect(event.detail).toHaveBeenCalledTimes(1);
    expect(experience.detail).not.toHaveBeenCalled();
  });

  it('answers 501, not 404, for a provider that cannot look events up by id', async () => {
    const skiddle = { ...provider('skiddle'), detailSupported: false };
    const result = await getActivity('skiddle:9001', { store: store(), providers: [skiddle], now });
    expect(result.status).toBe(501);
    expect(skiddle.detail).not.toHaveBeenCalled();
  });

  it('still serves a valid saved detail for a provider that cannot look events up', async () => {
    const skiddle = { ...provider('skiddle'), detailSupported: false };
    const kv = store();
    await kv.put(`activity:detail:skiddle:9001`, JSON.stringify({ value: eventFixture, expiresAt: now.getTime() + 60_000 }));
    const result = await getActivity('skiddle:9001', { store: kv, providers: [skiddle], now });
    expect(result.status).toBe(200);
    expect(skiddle.detail).not.toHaveBeenCalled();
  });

  it('answers 404 when a provider that can look events up says it is gone', async () => {
    const event = provider('ticketmaster', [], null);
    const result = await getActivity('tm:gone', { store: store(), providers: [event], now });
    expect(result.status).toBe(404);
  });

  it('filters title and category, ranks equal-distance items by rating, and pages with an opaque cursor', async () => {
    const base = summaryOf(experienceFixture);
    const items = Array.from({ length: 22 }, (_, index) => ({ ...base, id: `viator:fixture-${index}`, title: `Gallery ${index}`, category: 'Art', coordinates: { lat: query.lat, lng: query.lng },
      rating: index === 21 ? 5 : 2 }));
    const p = provider('viator', items);
    const services = { store: store(), providers: [p], now };
    const first = await searchActivities({ ...query, q: 'art' }, null, services);
    expect(first.status).toBe(200);
    const body = first.body as { items: ActivitySummary[]; cursor: string | null };
    expect(body.items).toHaveLength(20);
    expect(body.items[0]?.id).toBe('viator:fixture-21');
    expect(body.cursor).toBeTruthy();
    expect(validateAgainstContract('ActivityPage', first.body)).toEqual([]);
    const second = await searchActivities({ ...query, q: 'art' }, body.cursor, services);
    expect((second.body as { items: ActivitySummary[] }).items).toHaveLength(2);
    expect(p.search).toHaveBeenCalledTimes(1);
    expect((await searchActivities({ ...query, q: 'other' }, body.cursor, services)).status).toBe(400);
  });

  it('opens the circuit after five failures and skips the next call', async () => {
    const kv = store();
    const p = provider('skiddle');
    p.search.mockRejectedValue(new Error('offline'));
    for (let index = 0; index < 6; index++) {
      await searchActivities(query, null, { store: kv, providers: [p], now });
    }
    expect(p.search).toHaveBeenCalledTimes(5);
  });
});

describe('degraded marker', () => {
  it('is set once on failure and cleared on success', async () => {
    const kv = store();
    const bad = provider('skiddle');
    bad.search.mockRejectedValue(new Error('down'));
    await searchActivities(query, null, { store: kv, providers: [bad], now });
    expect(kv.data.get('activity:degraded:skiddle')).toBe(now.toISOString());

    const later = new Date(now.getTime() + 1000);
    await searchActivities({ ...query, q: 'again' }, null, { store: kv, providers: [bad], now: later });
    expect(kv.data.get('activity:degraded:skiddle')).toBe(now.toISOString());

    await searchActivities({ ...query, q: 'third' }, null, { store: kv, providers: [provider('skiddle')], now: later });
    expect(kv.data.has('activity:degraded:skiddle')).toBe(false);
  });
});
