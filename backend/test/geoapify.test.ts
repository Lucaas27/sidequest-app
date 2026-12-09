import { describe, expect, it } from 'vitest';
import { GeoapifyProvider, OSM_ATTRIBUTION, categoryLabel } from '../src/providers/geoapify';
import { ProviderError, type ProviderContext } from '../src/providers/adapter';
import type { ActivitySummary } from '../src/types';
import { DEFAULT_PLACE_CATEGORIES, MOOD_TABLE, placeCategoriesFor } from '../src/providers/moods';
import { placeDetailsBody, placesSearchBody, reverseBody } from './fixtures/geoapify';
import { validateAgainstContract } from './support/contract';
import moodSource from '../../lib/features/discovery/application/filter_controller.dart?raw';

const KEY = 'test-key-not-real';
const LONDON = { lat: 51.5, lng: -0.12 };

function context(): ProviderContext {
  return { now: new Date('2026-12-07T12:00:00Z'), signal: new AbortController().signal };
}

// A fetch stand-in. It records each URL and answers with the given status and body.
function stubFetch(status: number, body: unknown = null) {
  const calls: string[] = [];
  const fetcher = (async (input: RequestInfo | URL) => {
    calls.push(String(input));
    return new Response(body === null ? '' : JSON.stringify(body), {
      status,
      headers: { 'content-type': 'application/json' },
    });
  }) as typeof fetch;
  return { fetch: fetcher, calls };
}

// Resolves to the error a call rejected with. Fails the test if the call succeeds.
async function failureOf(call: Promise<unknown>): Promise<Error> {
  return call.then(
    () => {
      throw new Error('expected the call to fail');
    },
    (error: unknown) => error as Error,
  );
}

function provider(fetcher: typeof fetch) {
  return new GeoapifyProvider({ apiKey: KEY, fetch: fetcher, baseUrl: 'https://geo.example' });
}

describe('places search', () => {
  it('sends the circle filter, the mood categories, the limit and the offset', async () => {
    const stub = stubFetch(200, placesSearchBody);
    await provider(stub.fetch).searchPlaces(
      { ...LONDON, radiusMi: 5, moods: ['Outdoors'] },
      context(),
      { limit: 10, offset: 20 },
    );

    const url = new URL(stub.calls[0] ?? '');
    expect(url.pathname).toBe('/v2/places');
    expect(url.searchParams.get('categories')).toBe('leisure.park,natural');
    expect(url.searchParams.get('filter')).toBe('circle:-0.12,51.5,8047');
    expect(url.searchParams.get('limit')).toBe('10');
    expect(url.searchParams.get('offset')).toBe('20');
    expect(url.searchParams.get('apiKey')).toBe(KEY);
  });

  it('normalizes places to kind place and carries the attribution', async () => {
    const page = await provider(stubFetch(200, placesSearchBody).fetch).searchPlaces(
      { ...LONDON, moods: [] },
      context(),
    );

    expect(page.attribution).toEqual([OSM_ATTRIBUTION]);
    expect(page.items).toHaveLength(2);
    for (const item of page.items) {
      expect(validateAgainstContract('ActivitySummary', item)).toEqual([]);
      expect(item.kind).toBe('place');
      expect(item.source).toBe('geoapify');
    }
    expect(page.items[0]).toEqual({
      id: 'place:geoapify:fixture-riverside-park',
      kind: 'place',
      source: 'geoapify',
      title: 'Fixture Riverside Park',
      price: { kind: 'unknown', from: null, to: null, currency: null },
      coordinates: { lat: 51.5, lng: -0.12 },
      bookingUrl: 'https://park.example/fixture',
      imageUrl: null,
      imageCredit: null,
      startsAt: null,
      endsAt: null,
      venue: null,
      category: 'Park',
      address: 'Fixture Road, London',
      openingHours: '24/7',
    });
  });

  it('leaves bookingUrl out for a place with no website', async () => {
    const page = await provider(stubFetch(200, placesSearchBody).fetch).searchPlaces(
      { ...LONDON, moods: [] },
      context(),
    );
    const climbing = page.items[1] as ActivitySummary;

    expect(climbing.title).toBe('Fixture Climbing Wall');
    expect(climbing).not.toHaveProperty('bookingUrl');
    expect(climbing.openingHours).toBeNull();
    expect(climbing.category).toBe('Climbing');
    expect(validateAgainstContract('ActivitySummary', climbing)).toEqual([]);
  });

  it('filters by text query on the normalized title', async () => {
    const items = await provider(stubFetch(200, placesSearchBody).fetch).search(
      { ...LONDON, moods: [], q: 'climbing' },
      context(),
    );

    expect(items.map((item) => item.title)).toEqual(['Fixture Climbing Wall']);
  });
});

describe('reverse geocoding', () => {
  it('returns the neighbourhood and city for a coordinate', async () => {
    const stub = stubFetch(200, reverseBody);
    const place = await provider(stub.fetch).reverseNeighbourhood(LONDON, context());

    expect(new URL(stub.calls[0] ?? '').pathname).toBe('/v1/geocode/reverse');
    expect(place).toEqual({ neighbourhood: 'Fixture Quarter', city: 'London' });
  });

  it('returns nulls when the provider finds nothing', async () => {
    const place = await provider(stubFetch(200, { type: 'FeatureCollection', features: [] }).fetch).reverseNeighbourhood(
      LONDON,
      context(),
    );

    expect(place).toEqual({ neighbourhood: null, city: null });
  });
});

describe('place detail', () => {
  it('looks up a place by its namespaced id and returns the detail shape', async () => {
    const stub = stubFetch(200, placeDetailsBody);
    const detail = await provider(stub.fetch).detail('place:geoapify:fixture-riverside-park', context());

    expect(new URL(stub.calls[0] ?? '').searchParams.get('id')).toBe('fixture-riverside-park');
    expect(detail?.bookingUrl).toBe('https://park.example/fixture');
    expect(detail?.timeSlots).toEqual([]);
    expect(validateAgainstContract('ActivityDetail', detail)).toEqual([]);
  });

  it('returns null for ids from another provider without calling Geoapify', async () => {
    const stub = stubFetch(200, placeDetailsBody);

    expect(await provider(stub.fetch).detail('tm:G5vYZ9', context())).toBeNull();
    expect(stub.calls).toEqual([]);
  });
});

describe('provider failures', () => {
  it.each([
    [429, 'rate_limited'],
    [500, 'unavailable'],
    [503, 'unavailable'],
    [401, 'rejected'],
  ])('maps HTTP %i to %s', async (status, failure) => {
    const error = await failureOf(provider(stubFetch(status).fetch)
      .searchPlaces({ ...LONDON, moods: [] }, context()));

    expect(error).toBeInstanceOf(ProviderError);
    expect(error).toMatchObject({ provider: 'geoapify', failure, status });
  });

  it('keeps the key out of error messages', async () => {
    const error = await failureOf(provider(stubFetch(503).fetch)
      .reverseNeighbourhood(LONDON, context()));

    expect(error.message).not.toContain(KEY);
    expect(error.message).not.toContain('apiKey');
    expect(error.message).not.toContain('geo.example');
  });

  it('reports a network failure as unavailable without the URL', async () => {
    const failing = (async () => {
      throw new TypeError('fetch failed');
    }) as unknown as typeof fetch;
    const error = await failureOf(provider(failing)
      .searchPlaces({ ...LONDON, moods: [] }, context()));

    expect(error).toMatchObject({ failure: 'unavailable', status: null });
    expect(error.message).not.toContain(KEY);
  });

  it('reports a body that is not a FeatureCollection as bad_response', async () => {
    const error = await failureOf(provider(stubFetch(200, { features: 'nope' }).fetch)
      .searchPlaces({ ...LONDON, moods: [] }, context()));

    expect(error).toMatchObject({ failure: 'bad_response' });
  });
});

describe('mood table', () => {
  it('uses only allowed Geoapify category ids', () => {
    const allowed = new Set([
      'entertainment.culture',
      'leisure.park',
      'natural',
      'catering.bar',
      'catering.pub',
      'catering.cafe',
      'catering.restaurant',
    ]);
    const categories = [
      ...Object.values(MOOD_TABLE).flatMap((mood) => mood.geoapify),
      ...DEFAULT_PLACE_CATEGORIES,
    ];
    for (const category of categories) expect(allowed.has(category), category).toBe(true);
  });

  it('covers every mood in FilterOptions.moods', () => {
    const block = /static const List<String> moods = \[([\s\S]*?)\];/.exec(moodSource);
    expect(block).not.toBeNull();
    const moods = [...(block?.[1] ?? '').matchAll(/'([^']+)'/g)].map((m) => m[1]);

    expect(moods.length).toBeGreaterThan(0);
    expect(Object.keys(MOOD_TABLE).sort()).toEqual([...moods].sort());
  });

  it('falls back to the default place categories when the moods narrow nothing', () => {
    expect(placeCategoriesFor(['Solo friendly'])).toContain('leisure.park');
    expect(placeCategoriesFor([])).toEqual(placeCategoriesFor(['Solo friendly']));
  });
});

describe('categoryLabel', () => {
  it('names a place by its most specific category', () => {
    expect(categoryLabel(['entertainment', 'entertainment.culture.gallery'])).toBe('Gallery');
    expect(categoryLabel([])).toBeNull();
    expect(categoryLabel(undefined)).toBeNull();
  });
});
