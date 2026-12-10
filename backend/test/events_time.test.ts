import { describe, expect, it } from 'vitest';
import { windowFor, londonInstant, queryWindow } from '../src/providers/dates';
import { geohash } from '../src/providers/geohash';
import { ProviderPacer } from '../src/providers/pacer';
import { ProviderError } from '../src/providers/adapter';
import { NOW } from './support/fetch';

describe('windows in London time', () => {
  it('uses London midnight, which is UTC in winter and an hour earlier in summer', () => {
    expect(londonInstant(2026, 12, 8).toISOString()).toBe('2026-12-08T00:00:00.000Z');
    expect(londonInstant(2026, 7, 10).toISOString()).toBe('2026-07-09T23:00:00.000Z');
  });

  it('tonight runs from now to the next London midnight', () => {
    const window = windowFor('tonight', NOW);

    expect(window.from).toEqual(NOW);
    expect(window.to.toISOString()).toBe('2026-12-08T00:00:00.000Z');
  });

  it('the weekend from a Monday is the Friday to the Monday after', () => {
    const window = windowFor('weekend', NOW);

    expect(window.from.toISOString()).toBe('2026-12-11T00:00:00.000Z');
    expect(window.to.toISOString()).toBe('2026-12-14T00:00:00.000Z');
  });

  it('the weekend from a Sunday is the day itself to the next Monday', () => {
    const window = windowFor('weekend', new Date('2026-12-13T12:00:00Z'));

    expect(window.from.toISOString()).toBe('2026-12-13T00:00:00.000Z');
    expect(window.to.toISOString()).toBe('2026-12-14T00:00:00.000Z');
  });

  it('with no when, covers the next 30 days', () => {
    const window = windowFor(undefined, NOW);

    expect(window.to.getTime() - window.from.getTime()).toBe(30 * 86400000);
  });
});

describe('device date window', () => {
  it('preserves the supplied instants', () => {
    const window = queryWindow({ lat: 0, lng: 0, moods: [], from: '2026-12-11T03:00:00.000Z', until: '2026-12-14T03:00:00.000Z' }, NOW);
    expect(window.from.toISOString()).toBe('2026-12-11T03:00:00.000Z');
    expect(window.to.toISOString()).toBe('2026-12-14T03:00:00.000Z');
  });
});

describe('geohash', () => {
  it('encodes the reference point', () => {
    expect(geohash(57.64911, 10.40744, 11)).toBe('u4pruydqqvj');
  });
});

describe('ProviderPacer', () => {
  it('spaces calls by the minimum interval and waits for each slot', async () => {
    const waits: number[] = [];
    const pacer = new ProviderPacer({
      provider: 'ticketmaster',
      minIntervalMs: 200,
      dailyLimit: 10,
      now: () => 1000,
      sleep: async (ms) => {
        waits.push(ms);
      },
    });
    const signal = new AbortController().signal;
    await pacer.acquire(signal);
    await pacer.acquire(signal);
    await pacer.acquire(signal);

    expect(waits).toEqual([200, 400]);
  });

  it('refuses calls past the daily cap and resets on the next day', async () => {
    let now = Date.parse('2026-12-07T23:00:00Z');
    const pacer = new ProviderPacer({
      provider: 'skiddle',
      minIntervalMs: 0,
      dailyLimit: 1,
      now: () => now,
      sleep: async () => {},
    });
    const signal = new AbortController().signal;
    await pacer.acquire(signal);
    await expect(pacer.acquire(signal)).rejects.toBeInstanceOf(ProviderError);

    now = Date.parse('2026-12-08T00:30:00Z');
    await expect(pacer.acquire(signal)).resolves.toBeUndefined();
  });
});
