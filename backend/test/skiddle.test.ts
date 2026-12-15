import { afterEach, describe, expect, it, vi } from 'vitest';
import { SkiddleProvider, eventSummary, SKIDDLE_CREDIT } from '../src/providers/skiddle';
import { ProviderError } from '../src/providers/adapter';
import { skiddleEmptyBody, skiddleMalformedBody, skiddleSearchBody } from './fixtures/skiddle';
import { validateAgainstContract } from './support/contract';
import { context, failureOf, freePacer, stubFetch } from './support/fetch';

const KEY = 'test-key-not-real';
const LONDON = { lat: 51.5, lng: -0.12 };

function provider(fetcher: typeof fetch, pacer = freePacer('skiddle')) {
  return new SkiddleProvider({ apiKey: KEY, fetch: fetcher, baseUrl: 'https://sk.example', pacer });
}

afterEach(() => {
  vi.restoreAllMocks();
});

describe('events search request', () => {
  it('sends latitude, longitude and radius together, with the London date window and distance order', async () => {
    const stub = stubFetch(200, skiddleSearchBody);
    await provider(stub.fetch).search({ ...LONDON, radiusMi: 4, moods: [], when: 'weekend' }, context());

    const url = new URL(stub.calls[0] ?? '');
    expect(url.pathname).toBe('/api/v1/events/search/');
    expect(url.searchParams.get('api_key')).toBe(KEY);
    expect(url.searchParams.get('latitude')).toBe('51.5');
    expect(url.searchParams.get('longitude')).toBe('-0.12');
    expect(url.searchParams.get('radius')).toBe('4');
    // Weekend from Friday 11 Dec to Monday 14 Dec: the last day is Sunday 13 Dec.
    expect(url.searchParams.get('minDate')).toBe('2026-12-11');
    expect(url.searchParams.get('maxDate')).toBe('2026-12-13');
    expect(url.searchParams.get('order')).toBe('distance');
  });

  it('does not send a mood or a country filter', async () => {
    const stub = stubFetch(200, skiddleEmptyBody);
    await provider(stub.fetch).search({ ...LONDON, moods: ['Creative'] }, context());

    const url = new URL(stub.calls[0] ?? '');
    expect(url.searchParams.has('eventcode')).toBe(false);
    expect(url.searchParams.has('country')).toBe(false);
  });
});

describe('normal results', () => {
  it('normalizes each result to kind event with London start time, venue, price, image and link', async () => {
    const items = await provider(stubFetch(200, skiddleSearchBody).fetch).search({ ...LONDON, moods: [] }, context());

    expect(items).toHaveLength(2);
    for (const item of items) {
      expect(validateAgainstContract('ActivitySummary', item)).toEqual([]);
      expect(item.kind).toBe('event');
      expect(item.source).toBe('skiddle');
    }
    expect(items[0]).toEqual({
      id: 'skiddle:9001',
      kind: 'event',
      source: 'skiddle',
      title: 'Ritz Jazz Night',
      price: { kind: 'range', from: 22.5, to: 22.5, currency: 'GBP' },
      coordinates: { lat: 51.50748, lng: -0.1279 },
      bookingUrl: 'https://www.skiddle.com/whats-on/London/fixture-ritz-jazz-night/9001/',
      imageUrl: 'https://images.example/skiddle-jazz-large.jpg',
      imageCredit: SKIDDLE_CREDIT,
      thumbnailUrl: 'https://images.example/skiddle-jazz-small.jpg',
      startsAt: '2026-12-10T19:40:00.000Z',
      endsAt: null,
      venue: 'Fixture Ritz Hall',
      category: null,
      address: null,
      openingHours: null,
    });
  });

  it('reads a summer start time as British Summer Time', () => {
    const item = eventSummary({ id: 1, eventname: 'Summer Fair', date: '2026-07-10', starttime: '19:00' });

    expect(item?.startsAt).toBe('2026-07-10T18:00:00.000Z');
  });

  it('treats a Free entry price as free and an event without a start time as unknown', () => {
    const free = eventSummary({ id: 2, eventname: 'Market', entryprice: 'Free', date: '2026-12-11' });

    expect(free?.price.kind).toBe('free');
    expect(free?.startsAt).toBeNull();
  });
});

describe('empty results', () => {
  it('returns an empty list when results is empty', async () => {
    const items = await provider(stubFetch(200, skiddleEmptyBody).fetch).search({ ...LONDON, moods: [] }, context());

    expect(items).toEqual([]);
  });

  it('treats a 200 body without results as bad_response', async () => {
    const error = await failureOf(provider(stubFetch(200, { error: 0 }).fetch).search({ ...LONDON, moods: [] }, context()));

    expect(error).toMatchObject({ provider: 'skiddle', failure: 'bad_response' });
  });

  it('treats a body with an error field as bad_response', async () => {
    const error = await failureOf(provider(stubFetch(200, { error: 'Invalid key', results: [] }).fetch).search(
      { ...LONDON, moods: [] },
      context(),
    ));

    expect(error).toMatchObject({ failure: 'bad_response' });
  });
});

describe('malformed items', () => {
  it('skips a result without a name and keeps the rest', async () => {
    const items = await provider(stubFetch(200, skiddleMalformedBody).fetch).search({ ...LONDON, moods: [] }, context());

    expect(items.map((item) => item.id)).toEqual(['skiddle:9001', 'skiddle:9002']);
  });
});

describe('provider failures', () => {
  it.each([
    [429, 'rate_limited'],
    [400, 'rejected'],
    [500, 'unavailable'],
    [503, 'unavailable'],
  ])('maps HTTP %i to %s', async (status, failure) => {
    const error = await failureOf(provider(stubFetch(status).fetch).search({ ...LONDON, moods: [] }, context()));

    expect(error).toBeInstanceOf(ProviderError);
    expect(error).toMatchObject({ provider: 'skiddle', failure, status });
  });

  it('keeps the key and the URL out of error messages and logs', async () => {
    const log = vi.spyOn(console, 'log');
    const warn = vi.spyOn(console, 'warn');
    const err = vi.spyOn(console, 'error');
    const failing = (async () => {
      throw new TypeError(`fetch failed for api_key=${KEY}`);
    }) as unknown as typeof fetch;

    const error = await failureOf(provider(failing).search({ ...LONDON, moods: [] }, context()));

    expect(error.message).not.toContain(KEY);
    expect(error.message).not.toContain('api_key');
    expect(error.message).not.toContain('sk.example');
    expect(log).not.toHaveBeenCalled();
    expect(warn).not.toHaveBeenCalled();
    expect(err).not.toHaveBeenCalled();
  });

  it('returns null from detail without calling Skiddle until its endpoint is confirmed', async () => {
    const stub = stubFetch(200, skiddleSearchBody);

    expect(await provider(stub.fetch).detail('skiddle:9001', context())).toBeNull();
    expect(stub.calls).toEqual([]);
    expect(provider(stub.fetch).detailSupported).toBe(false);
  });
});
