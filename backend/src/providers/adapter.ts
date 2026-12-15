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
  // False when detail() cannot look an event up at all. Its null then means
  // "not looked up", never "removed", so the route must not report a 404.
  readonly detailSupported?: boolean;
  search(query: ActivityQuery, ctx: ProviderContext): Promise<ActivitySummary[]>;
  detail(id: string, ctx: ProviderContext): Promise<ActivityDetail | null>;
}

// Why a provider call failed. The message never carries the request URL,
// because the URL holds the provider key.
export type ProviderFailure = 'rate_limited' | 'unavailable' | 'rejected' | 'bad_response';

export class ProviderError extends Error {
  readonly provider: ProviderId;
  readonly failure: ProviderFailure;
  readonly status: number | null;

  constructor(provider: ProviderId, failure: ProviderFailure, status: number | null) {
    super(`${provider} call failed: ${failure}`);
    this.name = 'ProviderError';
    this.provider = provider;
    this.failure = failure;
    this.status = status;
  }
}
