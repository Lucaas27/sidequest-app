import type { ActivityDetail, ActivityQuery, ActivitySummary, ProviderId } from '../types';

// Every provider (Viator, Ticketmaster, Skiddle, Geoapify) implements this
// interface. The aggregator only talks to providers through it, so a provider
// can be added or swapped without touching the routes.
export interface ProviderContext {
  now: Date;
  // Aborted when the per-provider time budget runs out (see #89).
  signal: AbortSignal;
}

export interface ActivityProvider {
  readonly id: ProviderId;
  search(query: ActivityQuery, ctx: ProviderContext): Promise<ActivitySummary[]>;
  detail(id: string, ctx: ProviderContext): Promise<ActivityDetail | null>;
}
