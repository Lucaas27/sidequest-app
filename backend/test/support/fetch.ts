import { ProviderPacer } from '../../src/providers/pacer';
import type { ProviderContext } from '../../src/providers/adapter';

// Tests run with no network. A fetch stand-in records each URL and answers
// with the given status and body.
export function stubFetch(status: number, body: unknown = null) {
  const calls: string[] = [];
  const fetcher = (async (input: RequestInfo | URL) => {
    calls.push(String(input));
    return new Response(body === null ? '' : JSON.stringify(body), {
      status,
      headers: { 'content-type': 'application/json' },
    });
  }) as typeof fetch;
  return { fetch: fetcher, calls };
}

// Resolves to the error a call rejected with; fails if the call succeeds.
export async function failureOf(call: Promise<unknown>): Promise<Error> {
  return call.then(
    () => {
      throw new Error('expected the call to fail');
    },
    (error: unknown) => error as Error,
  );
}

// A pacer with no spacing, so tests do not wait between calls.
export function freePacer(provider: 'ticketmaster' | 'skiddle' = 'ticketmaster'): ProviderPacer {
  return new ProviderPacer({ provider, minIntervalMs: 0, dailyLimit: 1_000_000 });
}

export const NOW = new Date('2026-12-07T12:00:00Z');

export function context(): ProviderContext {
  return { now: NOW, signal: new AbortController().signal };
}
