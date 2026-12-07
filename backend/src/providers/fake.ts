import type { ActivityDetail, ActivityQuery, ActivitySummary, ProviderId } from '../types';
import type { ActivityProvider, ProviderContext } from './adapter';

// A provider that returns fixed data. Tests use it instead of a real provider,
// so nothing goes over the network and no key is needed. The fixtures are
// hand-written in the shape each provider's public docs describe.
export class FakeProvider implements ActivityProvider {
  readonly id: ProviderId;
  private readonly items: readonly ActivityDetail[];

  constructor(id: ProviderId, items: readonly ActivityDetail[]) {
    this.id = id;
    this.items = items;
  }

  async search(query: ActivityQuery, _ctx: ProviderContext): Promise<ActivitySummary[]> {
    return this.items
      .filter((item) => query.q === undefined || item.title.toLowerCase().includes(query.q.toLowerCase()))
      .map(summaryOf);
  }

  async detail(id: string, _ctx: ProviderContext): Promise<ActivityDetail | null> {
    return this.items.find((item) => item.id === id) ?? null;
  }
}

function summaryOf(detail: ActivityDetail): ActivitySummary {
  const { description: _d, durationMinutes: _m, groupSize: _g, skillLevel: _s, inclusions: _i, rating: _r, reviewCount: _c, hostName: _h, timeSlots: _t, photos: _p, ...summary } = detail;
  return summary;
}
