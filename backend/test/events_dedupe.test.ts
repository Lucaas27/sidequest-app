import { describe, expect, it } from 'vitest';
import { dedupeEvents, sameEvent, DEDUPE_TIME_MS } from '../src/providers/dedupe';
import { eventSummary as skiddleEvent } from '../src/providers/skiddle';
import { eventSummary as ticketmasterEvent } from '../src/providers/ticketmaster';
import { ticketmasterJazz } from './fixtures/ticketmaster';
import { skiddleRitzJazz, skiddleStalls } from './fixtures/skiddle';
import { validateAgainstContract } from './support/contract';
import type { ActivitySummary } from '../src/types';

const tm = () => ticketmasterEvent(ticketmasterJazz) as ActivitySummary;
const sk = () => skiddleEvent(skiddleRitzJazz) as ActivitySummary;

// Returns a copy of an event with some fields changed.
function variant(base: ActivitySummary, changes: Partial<ActivitySummary>): ActivitySummary {
  return { ...base, ...changes };
}

describe('dedupe', () => {
  it('merges the same event from two providers and keeps the Ticketmaster record', () => {
    const [merged, ...rest] = dedupeEvents([sk(), tm()]);

    expect(rest).toEqual([]);
    expect(merged?.source).toBe('ticketmaster');
    expect(merged?.id).toBe('tm:fixture-jazz-ritz');
    expect(merged?.alsoListedBy).toEqual(['skiddle']);
    expect(validateAgainstContract('ActivitySummary', merged)).toEqual([]);
  });

  it('keeps the Ticketmaster record whichever order the providers answer in', () => {
    const [merged] = dedupeEvents([tm(), sk()]);

    expect(merged?.source).toBe('ticketmaster');
    expect(merged?.alsoListedBy).toEqual(['skiddle']);
  });

  it('does not add alsoListedBy when nothing merged', () => {
    const out = dedupeEvents([tm(), skiddleEvent(skiddleStalls) as ActivitySummary]);

    expect(out).toHaveLength(2);
    for (const item of out) expect(item).not.toHaveProperty('alsoListedBy');
  });

  it('merges at exactly 15 minutes and not beyond', () => {
    const near = variant(sk(), { startsAt: new Date(Date.parse(tm().startsAt ?? '') + DEDUPE_TIME_MS).toISOString() });
    const late = variant(sk(), { startsAt: new Date(Date.parse(tm().startsAt ?? '') + DEDUPE_TIME_MS + 1000).toISOString() });

    expect(dedupeEvents([near, tm()])).toHaveLength(1);
    expect(dedupeEvents([late, tm()])).toHaveLength(2);
  });

  it('does not merge a near miss in time (30 minutes apart)', () => {
    const late = variant(sk(), { startsAt: '2026-12-10T20:00:00.000Z' });

    expect(dedupeEvents([late, tm()])).toHaveLength(2);
  });

  it('does not merge a near miss in place (about 300 m away)', () => {
    const far = variant(sk(), { coordinates: { lat: 51.5101, lng: -0.1279 } });

    expect(dedupeEvents([far, tm()])).toHaveLength(2);
  });

  it('merges a venue about 80 m away and not one about 300 m away', () => {
    const close = variant(sk(), { coordinates: { lat: 51.50775, lng: -0.1279 } });
    expect(dedupeEvents([close, tm()])).toHaveLength(1);
  });

  it('does not merge a different event at the same venue and time', () => {
    const other = variant(sk(), { title: 'Comedy Night' });

    expect(dedupeEvents([other, tm()])).toHaveLength(2);
  });

  it('does not merge when either event has no coordinates or no start time', () => {
    expect(dedupeEvents([variant(sk(), { coordinates: null }), tm()])).toHaveLength(2);
    expect(dedupeEvents([variant(sk(), { startsAt: null }), tm()])).toHaveLength(2);
  });

  it('does not merge two records from the same provider', () => {
    const second = variant(tm(), { id: 'tm:fixture-other' });

    expect(dedupeEvents([tm(), second])).toHaveLength(2);
    expect(sameEvent(tm(), second)).toBe(false);
  });

  it('matches names that share most words and rejects names that share few', () => {
    expect(sameEvent(tm(), sk())).toBe(true);
    expect(sameEvent(tm(), variant(sk(), { title: 'Jazz Brunch Club' }))).toBe(false);
  });
});
