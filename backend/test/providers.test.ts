import { env } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';
import { FakeProvider } from '../src/providers/fake';
import type { ProviderContext } from '../src/providers/adapter';
import { fixtures, eventFixture } from './fixtures/activities';
import { validateAgainstContract } from './support/contract';

function context(): ProviderContext {
  return { now: new Date('2026-12-07T12:00:00Z'), signal: new AbortController().signal };
}

describe('FakeProvider', () => {
  const provider = new FakeProvider('ticketmaster', fixtures);

  it('returns summaries that match the ActivitySummary schema', async () => {
    const items = await provider.search({ lat: 51.5, lng: -0.1, moods: [] }, context());

    expect(items).toHaveLength(fixtures.length);
    for (const item of items) {
      expect(validateAgainstContract('ActivitySummary', item)).toEqual([]);
      expect(item).not.toHaveProperty('timeSlots');
    }
  });

  it('filters by text query', async () => {
    const items = await provider.search({ lat: 51.5, lng: -0.1, moods: [], q: 'jazz' }, context());

    expect(items.map((item) => item.id)).toEqual([eventFixture.id]);
  });

  it('returns the full detail for a known id, and null for an unknown one', async () => {
    expect(await provider.detail(eventFixture.id, context())).toEqual(eventFixture);
    expect(await provider.detail('tm:NOPE', context())).toBeNull();
  });
});

describe('bindings from wrangler.toml', () => {
  it('exposes the KV and D1 bindings by name', () => {
    expect(env.CACHE).toBeDefined();
    expect(env.DB).toBeDefined();
  });
});
