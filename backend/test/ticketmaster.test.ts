import { afterEach, describe, expect, it, vi } from 'vitest';
import { TicketmasterProvider, eventSummary, TICKETMASTER_CREDIT } from '../src/providers/ticketmaster';
import { ProviderError } from '../src/providers/adapter';
import { geohash } from '../src/providers/geohash';
import { ProviderPacer } from '../src/providers/pacer';
import { MOOD_TABLE, TICKETMASTER_SEGMENTS, ticketmasterSegmentsFor } from '../src/providers/moods';
import {
  ticketmasterEmptyBody,
  ticketmasterEventBody,
  ticketmasterMalformedBody,
  ticketmasterSearchBody,
} from './fixtures/ticketmaster';
import { validateAgainstContract } from './support/contract';
import { context, failureOf, freePacer, NOW, stubFetch } from './support/fetch';

const KEY = 'test-key-not-real';
const LONDON = { lat: 51.5, lng: -0.12 };

function provider(fetcher: typeof fetch, pacer = freePacer()) {
  return new TicketmasterProvider({ apiKey: KEY, fetch: fetcher, baseUrl: 'https://tm.example', pacer });
}

afterEach(() => {
  vi.restoreAllMocks();
});

describe('events search request', () => {
  it('sends the v2 parameters for a point, radius, window and launch country', async () => {
    const stub = stubFetch(200, ticketmasterSearchBody);
    await provider(stub.fetch).search({ ...LONDON, radiusMi: 3, moods: [], when: 'tomorrow' }, context());

    const url = new URL(stub.calls[0] ?? '');
    expect(url.pathname).toBe('/discovery/v2/events.json');
    expect(url.searchParams.get('apikey')).toBe(KEY);
    expect(url.searchParams.get('geoPoint')).toBe(geohash(LONDON.lat, LONDON.lng, 9));
    expect(url.searchParams.has('latlong')).toBe(false);
    expect(url.searchParams.get('radius')).toBe('3');
    expect(url.searchParams.get('unit')).toBe('miles');
    expect(url.searchParams.get('countryCode')).toBe('GB');
    expect(url.searchParams.get('sort')).toBe('distance,asc');
    // Tomorrow in London (GMT in December): 8 Dec 00:00 to 9 Dec 00:00.
    expect(url.searchParams.get('startDateTime')).toBe('2026-12-08T00:00:00Z');
    expect(url.searchParams.get('endDateTime')).toBe('2026-12-09T00:00:00Z');
    expect(url.searchParams.has('classificationName')).toBe(false);
  });

  it('narrows by the classification segment of the moods', async () => {
    const stub = stubFetch(200, ticketmasterSearchBody);
    await provider(stub.fetch).search({ ...LONDON, moods: ['Creative', 'Cozy night'] }, context());

    expect(new URL(stub.calls[0] ?? '').searchParams.get('classificationName')).toBe('Arts & Theatre,Music');
  });

  it('passes the text query as keyword', async () => {
    const stub = stubFetch(200, ticketmasterEmptyBody);
    await provider(stub.fetch).search({ ...LONDON, moods: [], q: ' jazz ' }, context());

    expect(new URL(stub.calls[0] ?? '').searchParams.get('keyword')).toBe('jazz');
  });
});

describe('normal results', () => {
  it('normalizes each event to kind event with its time, venue, price, image and ticket page', async () => {
    const items = await provider(stubFetch(200, ticketmasterSearchBody).fetch).search(
      { ...LONDON, moods: [] },
      context(),
    );

    expect(items).toHaveLength(3);
    for (const item of items) {
      expect(validateAgainstContract('ActivitySummary', item)).toEqual([]);
      expect(item.kind).toBe('event');
      expect(item.source).toBe('ticketmaster');
    }
    expect(items[0]).toEqual({
      id: 'tm:fixture-jazz-ritz',
      kind: 'event',
      source: 'ticketmaster',
      title: 'Jazz at the Ritz',
      price: { kind: 'range', from: 20, to: 45, currency: 'GBP' },
      coordinates: { lat: 51.50745, lng: -0.12785 },
      bookingUrl: 'https://www.ticketmaster.co.uk/event/fixture-jazz-ritz',
      imageUrl: 'https://images.example/fixture-jazz-large.jpg',
      imageCredit: TICKETMASTER_CREDIT,
      thumbnailUrl: 'https://images.example/fixture-jazz-small.jpg',
      featuredImage: { url: 'https://images.example/fixture-jazz-large.jpg', width: 1024, height: 576 },
      startsAt: '2026-12-10T19:30:00.000Z',
      endsAt: null,
      venue: 'Fixture Ritz Hall',
      category: null,
      address: null,
      openingHours: null,
    });
  });

  it('reports a zero price range as free and a missing one as unknown', async () => {
    const items = await provider(stubFetch(200, ticketmasterSearchBody).fetch).search(
      { ...LONDON, moods: [] },
      context(),
    );

    expect(items[1]?.price).toEqual({ kind: 'unknown', from: null, to: null, currency: null });
    expect(items[2]?.price).toEqual({ kind: 'free', from: null, to: null, currency: null });
  });
});

describe('empty results', () => {
  it('returns an empty list for a page with no _embedded block', async () => {
    const items = await provider(stubFetch(200, ticketmasterEmptyBody).fetch).search(
      { ...LONDON, moods: [] },
      context(),
    );

    expect(items).toEqual([]);
  });

  it('treats a 200 body that is neither events nor a page as bad_response', async () => {
    const error = await failureOf(provider(stubFetch(200, { unexpected: true }).fetch).search(
      { ...LONDON, moods: [] },
      context(),
    ));

    expect(error).toMatchObject({ provider: 'ticketmaster', failure: 'bad_response' });
  });
});

describe('malformed items', () => {
  it('skips an item without a name and keeps the rest', async () => {
    const items = await provider(stubFetch(200, ticketmasterMalformedBody).fetch).search(
      { ...LONDON, moods: [] },
      context(),
    );

    expect(items.map((item) => item.id)).toEqual(['tm:fixture-jazz-ritz', 'tm:fixture-comedy-gala']);
  });

  it('drops coordinates that are out of range instead of failing', () => {
    const item = eventSummary({
      ...ticketmasterEventBody,
      _embedded: { venues: [{ name: 'Nowhere', location: { latitude: '123', longitude: '0' } }] },
    });

    expect(item?.coordinates).toBeNull();
    expect(item?.venue).toBe('Nowhere');
  });
});

describe('provider failures', () => {
  it.each([
    [429, 'rate_limited'],
    [500, 'unavailable'],
    [503, 'unavailable'],
    [401, 'rejected'],
  ])('maps HTTP %i to %s', async (status, failure) => {
    const error = await failureOf(provider(stubFetch(status).fetch).search({ ...LONDON, moods: [] }, context()));

    expect(error).toBeInstanceOf(ProviderError);
    expect(error).toMatchObject({ provider: 'ticketmaster', failure, status });
  });

  it('keeps the key and the URL out of error messages and logs', async () => {
    const log = vi.spyOn(console, 'log');
    const warn = vi.spyOn(console, 'warn');
    const err = vi.spyOn(console, 'error');
    const failing = (async () => {
      throw new TypeError(`fetch failed for apikey=${KEY}`);
    }) as unknown as typeof fetch;

    const error = await failureOf(provider(failing).search({ ...LONDON, moods: [] }, context()));

    expect(error.message).not.toContain(KEY);
    expect(error.message).not.toContain('apikey');
    expect(error.message).not.toContain('tm.example');
    expect(log).not.toHaveBeenCalled();
    expect(warn).not.toHaveBeenCalled();
    expect(err).not.toHaveBeenCalled();
  });

  it('does not log request URLs on success', async () => {
    const log = vi.spyOn(console, 'log');
    await provider(stubFetch(200, ticketmasterSearchBody).fetch).search({ ...LONDON, moods: [] }, context());

    expect(log).not.toHaveBeenCalled();
  });

  it('stops before the call when the daily cap is used up', async () => {
    const stub = stubFetch(200, ticketmasterSearchBody);
    const pacer = new ProviderPacer({ provider: 'ticketmaster', minIntervalMs: 0, dailyLimit: 1, now: () => NOW.getTime() });
    const tm = provider(stub.fetch, pacer);
    await tm.search({ ...LONDON, moods: [] }, context());

    const error = await failureOf(tm.search({ ...LONDON, moods: [] }, context()));
    expect(error).toMatchObject({ failure: 'rate_limited' });
    expect(stub.calls).toHaveLength(1);
  });
});

describe('detail', () => {
  it('looks up an event by its namespaced id', async () => {
    const stub = stubFetch(200, ticketmasterEventBody);
    const detail = await provider(stub.fetch).detail('tm:fixture-jazz-ritz', context());

    expect(new URL(stub.calls[0] ?? '').pathname).toBe('/discovery/v2/events/fixture-jazz-ritz.json');
    expect(detail?.id).toBe('tm:fixture-jazz-ritz');
    expect(validateAgainstContract('ActivityDetail', detail)).toEqual([]);
  });

  it('returns null for another provider id without calling Ticketmaster', async () => {
    const stub = stubFetch(200, ticketmasterEventBody);
    expect(await provider(stub.fetch).detail('place:geoapify:x', context())).toBeNull();
    expect(stub.calls).toEqual([]);
  });
});

describe('segment table', () => {
  it('has a row for every mood in the mood table', () => {
    expect(Object.keys(TICKETMASTER_SEGMENTS).sort()).toEqual(Object.keys(MOOD_TABLE).sort());
  });

  it('narrows nothing when the moods have no segment', () => {
    expect(ticketmasterSegmentsFor(['Food & coffee'])).toEqual([]);
    expect(ticketmasterSegmentsFor(['Solo friendly'])).toEqual(['Arts & Theatre']);
  });
});
