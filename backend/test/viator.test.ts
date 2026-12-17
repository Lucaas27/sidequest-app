import { afterEach, describe, expect, it, vi } from 'vitest';
import {
  DESTINATIONS_KEY,
  VIATOR_CREDIT,
  ViatorProvider,
  loadDestinations,
  nearestDestination,
  summaryOf,
  timeSlotsOf,
  type Destination,
  type DestinationStore,
} from '../src/providers/viator';
import { ProviderError } from '../src/providers/adapter';
import { validateAgainstContract } from './support/contract';
import { context } from './support/fetch';
import {
  emptyScheduleBody,
  emptySearchBody,
  locationsBody,
  productBody,
  scheduleBody,
  searchBody,
  taxonomyBody,
} from './fixtures/viator';

const KEY = 'test-key-not-real';
const LONDON = { lat: 51.5, lng: -0.12 };
const BASE = 'https://viator.example/partner';

interface Sent {
  url: string;
  method: string;
  headers: Record<string, string>;
  body: unknown;
}

// Routes each request by path to a canned answer, and records what was sent.
// Unmatched paths answer 404.
function router(routes: Record<string, { status: number; body?: unknown } | ((sent: Sent) => { status: number; body?: unknown })>) {
  const sent: Sent[] = [];
  const fetcher = (async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = String(input);
    const headers = { ...(init?.headers as Record<string, string> | undefined) };
    const entry: Sent = {
      url,
      method: init?.method ?? 'GET',
      headers,
      body: typeof init?.body === 'string' ? JSON.parse(init.body) : undefined,
    };
    sent.push(entry);
    const path = url.replace(BASE, '').split('?')[0] ?? '';
    const route = routes[path] ?? routes[path.replace(/\/[^/]+$/, '/{code}')];
    const answer = typeof route === 'function' ? route(entry) : route ?? { status: 404 };
    return new Response(answer.body === undefined ? '' : JSON.stringify(answer.body), {
      status: answer.status,
      headers: { 'content-type': 'application/json' },
    });
  }) as typeof fetch;
  return { fetch: fetcher, sent };
}

function memoryStore(initial?: Record<string, string>): DestinationStore & { values: Map<string, string> } {
  const values = new Map(Object.entries(initial ?? {}));
  return {
    values,
    get: async (key) => values.get(key) ?? null,
    put: async (key, value) => {
      values.set(key, value);
    },
  };
}

// A store that already holds the taxonomy, as the daily refresh would leave it.
function storeWithTaxonomy() {
  const destinations: Destination[] = [
    { id: '77', name: 'Fixture London', center: { lat: 51.5, lng: -0.12 } },
    { id: '99', name: 'Fixture Edinburgh', center: { lat: 55.95, lng: -3.19 } },
  ];
  return memoryStore({ [DESTINATIONS_KEY]: JSON.stringify(destinations) });
}

function provider(fetcher: typeof fetch, store = storeWithTaxonomy()) {
  return new ViatorProvider({ apiKey: KEY, fetch: fetcher, baseUrl: BASE, store });
}

const okRoutes = {
  '/products/search': { status: 200, body: searchBody },
  '/locations/bulk': { status: 200, body: locationsBody },
  '/products/fixture-pottery-class': { status: 200, body: productBody },
  '/availability/schedules/fixture-pottery-class': { status: 200, body: scheduleBody },
};

afterEach(() => {
  vi.restoreAllMocks();
});

describe('destination resolution', () => {
  const destinations: Destination[] = [
    { id: 'wide', name: 'Wide', center: { lat: 51.5, lng: -0.1 } },
    { id: 'tight', name: 'Tight', center: { lat: 51.4, lng: -0.2 } },
    { id: 'far', name: 'Far', center: { lat: 55.95, lng: -3.19 } },
  ];

  it('picks the closest center', () => {
    expect(nearestDestination({ lat: 51.5, lng: -0.1 }, destinations)?.id).toBe('wide');
  });

  it('picks the nearest center for a distant point', () => {
    expect(nearestDestination({ lat: 56, lng: -3 }, destinations)?.id).toBe('far');
  });

  it('returns null when no destination has a position', () => {
    expect(nearestDestination(LONDON, [{ id: 'x', name: 'X', center: null }])).toBeNull();
    expect(nearestDestination(LONDON, [])).toBeNull();
  });
});

describe('search request', () => {
  it('posts to products/search with the key in the header and not in the URL', async () => {
    const stub = router(okRoutes);
    await provider(stub.fetch).search({ ...LONDON, moods: [] }, context());

    const request = stub.sent[0];
    expect(request?.method).toBe('POST');
    expect(request?.url).toBe(`${BASE}/products/search`);
    expect(request?.headers['exp-api-key']).toBe(KEY);
    expect(request?.headers.accept).toBe('application/json;version=2.0');
    expect(request?.url).not.toContain(KEY);
  });

  it('sends the nearest destination, the date window and paging', async () => {
    const stub = router(okRoutes);
    await provider(stub.fetch).search({ ...LONDON, moods: [], when: 'tomorrow' }, context());

    const body = stub.sent[0]?.body as { filtering: Record<string, unknown>; pagination: unknown; currency: string };
    expect(body.filtering.destination).toBe('77');
    // Tomorrow in London (GMT in December).
    expect(body.filtering.startDate).toBe('2026-12-08');
    expect(body.filtering.endDate).toBe('2026-12-08');
    expect(body.pagination).toEqual({ start: 1, count: 50 });
    expect(body.currency).toBe('GBP');
    expect(body.filtering).not.toHaveProperty('tags');
  });

  it('defaults the window to the next 30 days and maps the price ceiling', async () => {
    const stub = router(okRoutes);
    await provider(stub.fetch).search({ ...LONDON, moods: [], maxPrice: 60 }, context());

    const filtering = (stub.sent[0]?.body as { filtering: Record<string, unknown> }).filtering;
    expect(filtering.startDate).toBe('2026-12-07');
    expect(filtering.endDate).toBe('2027-01-06');
    expect(filtering.highestPrice).toBe(60);
  });

  it('makes no call when no destination is known for the point', async () => {
    const stub = router(okRoutes);
    const items = await provider(stub.fetch, memoryStore()).search({ ...LONDON, moods: [] }, context());

    expect(items).toEqual([]);
    expect(stub.sent).toHaveLength(0);
  });
});

describe('search results', () => {
  it('normalizes a product to an experience with the booking URL and cover image', async () => {
    const items = await provider(router(okRoutes).fetch).search({ ...LONDON, moods: [] }, context());

    const pottery = items.find((item) => item.id === 'viator:fixture-pottery-class');
    expect(pottery).toBeDefined();
    expect(validateAgainstContract('ActivitySummary', pottery)).toEqual([]);
    expect(pottery).toMatchObject({
      kind: 'experience',
      source: 'viator',
      title: 'Fixture Pottery Wheel Class',
      price: { kind: 'range', from: 42, to: null, currency: 'GBP' },
      coordinates: { lat: 51.5033, lng: -0.1195 },
      imageUrl: 'https://images.example/fixture-pottery-480.jpg',
      imageCredit: 'Fixture Photos',
      startsAt: null,
      endsAt: null,
    });
  });

  it('offers a small thumbnail and a large photo with its stated size', async () => {
    const items = await provider(router(okRoutes).fetch).search({ ...LONDON, moods: [] }, context());
    const pottery = items.find((item) => item.id === 'viator:fixture-pottery-class');

    expect(pottery?.thumbnailUrl).toBe('https://images.example/fixture-pottery-480.jpg');
    expect(pottery?.featuredImage).toEqual({ url: 'https://images.example/fixture-pottery-1080.jpg', width: 1080, height: 900 });
  });

  it('offers no large photo when no variant is wide enough', () => {
    const summary = summaryOf(
      {
        productCode: 'fixture-x',
        title: 'X',
        pricing: { summary: { fromPrice: 5 }, currency: 'GBP' },
        images: [{ variants: [{ url: 'https://images.example/x-300.jpg', width: 300, height: 200 }] }],
      },
      null,
    );
    expect(summary?.thumbnailUrl).toBe('https://images.example/x-300.jpg');
    expect(summary).not.toHaveProperty('featuredImage');
  });

  it('keeps the productUrl tracking parameters as the booking URL', async () => {
    const items = await provider(router(okRoutes).fetch).search({ ...LONDON, moods: [] }, context());
    const pottery = items.find((item) => item.id === 'viator:fixture-pottery-class');

    expect(pottery?.bookingUrl).toBe(
      'https://www.viator.example/fixture-pottery-class?pid=fixture-affiliate&mcid=fixture&medium=api&campaign=sidequest',
    );
  });

  it('reports a free product and a product with no images or location', () => {
    const free = summaryOf(
      { productCode: 'fixture-walk', title: 'Walk', pricing: { summary: { fromPrice: 0 }, currency: 'GBP' }, images: [] },
      null,
    );
    expect(free).toMatchObject({ price: { kind: 'free' }, imageUrl: null, imageCredit: null, coordinates: null });
    expect(free).not.toHaveProperty('bookingUrl');
  });

  it('skips a malformed product and filters by the text query', async () => {
    const items = await provider(router(okRoutes).fetch).search({ ...LONDON, moods: [], q: 'walking' }, context());

    expect(items.map((item) => item.id)).toEqual(['viator:fixture-walking-tour']);
  });

  it('returns no items for a destination with no products', async () => {
    const stub = router({
      ...okRoutes,
      '/products/search': { status: 200, body: emptySearchBody },
    });
    const items = await provider(stub.fetch).search({ ...LONDON, moods: [] }, context());

    expect(items).toEqual([]);
    expect(stub.sent.map((request) => request.url)).toEqual([`${BASE}/products/search`]);
  });
});

describe('detail', () => {
  it('returns the product with time slots, in order and without invalid ones', async () => {
    const detail = await provider(router(okRoutes).fetch).detail('viator:fixture-pottery-class', context());

    expect(detail).not.toBeNull();
    expect(validateAgainstContract('ActivityDetail', detail)).toEqual([]);
    expect(detail?.timeSlots).toEqual([
      { startsAt: '2026-12-09T14:00:00.000Z', available: null, priceFrom: null },
      { startsAt: '2026-12-10T10:00:00.000Z', available: null, priceFrom: null },
    ]);
    expect(detail).toMatchObject({
      description: 'Two hours at the wheel with a fixture teacher. Hand-written fixture text.',
      rating: 4.8,
      reviewCount: 312,
      durationMinutes: null,
      groupSize: null,
      skillLevel: null,
      hostName: null,
      inclusions: [],
      photos: ['https://images.example/fixture-pottery-480.jpg', 'https://images.example/fixture-bowls-480.jpg'],
    });
  });

  it('returns an empty slot list when the product has no schedule', async () => {
    const stub = router({
      ...okRoutes,
      '/availability/schedules/fixture-pottery-class': { status: 200, body: emptyScheduleBody },
    });
    const detail = await provider(stub.fetch).detail('viator:fixture-pottery-class', context());

    expect(detail?.timeSlots).toEqual([]);
  });

  it('returns null for an unknown product and for an id from another provider', async () => {
    const stub = router(okRoutes);
    const p = provider(stub.fetch);

    expect(await p.detail('viator:fixture-missing', context())).toBeNull();
    expect(await p.detail('tm:fixture-event', context())).toBeNull();
    expect(stub.sent.some((request) => request.url.endsWith('/products/fixture-missing'))).toBe(true);
  });
});

describe('provider failures', () => {
  it('maps a 429 from search to rate_limited', async () => {
    const error = await failure(provider(router({ ...okRoutes, '/products/search': { status: 429 } }).fetch).search({ ...LONDON, moods: [] }, context()));

    expect(error).toBeInstanceOf(ProviderError);
    expect(error).toMatchObject({ failure: 'rate_limited', status: 429 });
  });

  it('maps a 5xx from search to unavailable', async () => {
    const error = await failure(provider(router({ ...okRoutes, '/products/search': { status: 503 } }).fetch).search({ ...LONDON, moods: [] }, context()));

    expect(error).toMatchObject({ failure: 'unavailable', status: 503 });
  });

  it('maps a 429 and a 5xx from detail, but a 404 is a missing product', async () => {
    const limited = await failure(provider(router({ ...okRoutes, '/products/fixture-pottery-class': { status: 429 } }).fetch).detail('viator:fixture-pottery-class', context()));
    expect(limited).toMatchObject({ failure: 'rate_limited', status: 429 });

    const broken = await failure(provider(router({ ...okRoutes, '/availability/schedules/fixture-pottery-class': { status: 500 } }).fetch).detail('viator:fixture-pottery-class', context()));
    expect(broken).toMatchObject({ failure: 'unavailable', status: 500 });

    const missing = await provider(router({ ...okRoutes, '/products/fixture-pottery-class': { status: 404 } }).fetch).detail('viator:fixture-pottery-class', context());
    expect(missing).toBeNull();
  });

  it('treats a network failure as unavailable with no status', async () => {
    const fetcher = (async () => {
      throw new TypeError('socket closed');
    }) as unknown as typeof fetch;
    const error = await failure(provider(fetcher).search({ ...LONDON, moods: [] }, context()));

    expect(error).toMatchObject({ failure: 'unavailable', status: null });
  });

  it('keeps the key and the request headers out of error messages', async () => {
    const error = await failure(provider(router({ ...okRoutes, '/products/search': { status: 500 } }).fetch).search({ ...LONDON, moods: [] }, context()));

    expect(error.message).not.toContain(KEY);
    expect(error.message).not.toContain('exp-api-key');
    expect(error.message).not.toContain(BASE);
  });
});

describe('logging', () => {
  it('writes nothing to the console during search and detail', async () => {
    const spies = ['log', 'info', 'warn', 'error', 'debug'].map((method) =>
      vi.spyOn(console, method as 'log').mockImplementation(() => {}),
    );
    const p = provider(router(okRoutes).fetch);
    await p.search({ ...LONDON, moods: [] }, context());
    await p.detail('viator:fixture-pottery-class', context());

    for (const spy of spies) expect(spy).not.toHaveBeenCalled();
  });
});

describe('destination taxonomy refresh', () => {
  it('stores the destinations under one key and reads them back', async () => {
    const store = memoryStore();
    const p = provider(router({ '/destinations': { status: 200, body: taxonomyBody } }).fetch, store);
    const count = await p.refreshDestinations(context());

    expect(count).toBe(2);
    const stored = await loadDestinations(store);
    expect(stored.map((destination) => destination.id)).toEqual(['77', '99']);
    expect(stored[0]?.center).toEqual({ lat: 51.5, lng: -0.12 });
  });

  it('reads an unparseable stored taxonomy as empty', async () => {
    expect(await loadDestinations(memoryStore({ [DESTINATIONS_KEY]: '{not json' }))).toEqual([]);
  });
});

describe('time slot parsing', () => {
  it('expands documented recurring schedules and excludes unavailable dates', () => {
    const body = { bookableItems: [{ seasons: [{ startDate: '2026-12-09', endDate: '2026-12-11', pricingRecords: [{ daysOfWeek: ['WEDNESDAY', 'THURSDAY', 'FRIDAY'], timedEntries: [{ startTime: '09:00', unavailableDates: [{ date: '2026-12-10', reason: 'SOLD_OUT' }] }, { startTime: 'bad' }] }] }] }] };
    expect(timeSlotsOf(body, new Date('2026-12-09T00:00:00Z')).map((slot) => slot.startsAt)).toEqual(['2026-12-09T09:00:00.000Z', '2026-12-11T09:00:00.000Z']);
  });

  it('returns no slots for a body without bookable items', () => {
    expect(timeSlotsOf(null)).toEqual([]);
  });
});

describe('credits', () => {
  it('credits Viator when an image has no source of its own', () => {
    const summary = summaryOf(
      {
        productCode: 'fixture-no-source',
        title: 'No source',
        images: [{ variants: [{ url: 'https://images.example/fixture-x.jpg', width: 600 }] }],
      },
      null,
    );

    expect(summary?.imageCredit).toBe(VIATOR_CREDIT);
  });
});

async function failure(call: Promise<unknown>): Promise<ProviderError & Error> {
  return call.then(
    () => {
      throw new Error('expected the call to fail');
    },
    (error: unknown) => error as ProviderError & Error,
  );
}
