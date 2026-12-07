import type { ProviderId } from '../types';
import { ProviderError } from './adapter';

// Keeps one provider under its published limits: a minimum gap between calls
// (Ticketmaster: 5 requests a second) and a daily cap (Ticketmaster: 5,000 a day).
// The state lives in one isolate. Cloudflare runs many isolates, so this does
// not give an exact daily count across the whole Worker; the shared quota
// guard in #89 (KV) does that. This pacer stops a single isolate from
// bursting past the per-second limit.
export interface PacerOptions {
  provider: ProviderId;
  minIntervalMs: number;
  dailyLimit: number;
  now?: () => number;
  sleep?: (ms: number, signal: AbortSignal) => Promise<void>;
}

const defaultSleep = (ms: number, signal: AbortSignal) =>
  new Promise<void>((resolve) => {
    if (signal.aborted) return resolve();
    const timer = setTimeout(resolve, ms);
    signal.addEventListener('abort', () => {
      clearTimeout(timer);
      resolve();
    });
  });

export class ProviderPacer {
  private readonly options: PacerOptions;
  private nextSlot = 0;
  private day = '';
  private count = 0;

  constructor(options: PacerOptions) {
    this.options = options;
  }

  // Reserves a call slot. Waits when the last call was too recent; throws a
  // rate_limited ProviderError when the daily cap is used up.
  async acquire(signal: AbortSignal): Promise<void> {
    const now = (this.options.now ?? Date.now)();
    const day = new Date(now).toISOString().slice(0, 10);
    if (day !== this.day) {
      this.day = day;
      this.count = 0;
    }
    if (this.count >= this.options.dailyLimit) {
      throw new ProviderError(this.options.provider, 'rate_limited', null);
    }
    this.count += 1;

    const slot = Math.max(now, this.nextSlot);
    this.nextSlot = slot + this.options.minIntervalMs;
    const wait = slot - now;
    if (wait > 0) await (this.options.sleep ?? defaultSleep)(wait, signal);
  }
}
