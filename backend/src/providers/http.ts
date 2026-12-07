import type { ProviderId } from '../types';
import { ProviderError, type ProviderFailure } from './adapter';

// One GET for a provider. The URL carries the provider key, so it is never put
// in an error message or a log line; the failure is only the category and the
// HTTP status.
export async function getJson(
  fetcher: typeof fetch,
  url: string,
  signal: AbortSignal,
  provider: ProviderId,
): Promise<{ status: number; body: unknown }> {
  let response: Response;
  try {
    response = await fetcher(url, { signal, headers: { accept: 'application/json' } });
  } catch {
    throw new ProviderError(provider, 'unavailable', null);
  }
  if (!response.ok) {
    throw new ProviderError(provider, failureFor(response.status), response.status);
  }
  try {
    return { status: response.status, body: await response.json() };
  } catch {
    throw new ProviderError(provider, 'bad_response', response.status);
  }
}

export function failureFor(status: number): ProviderFailure {
  if (status === 429) return 'rate_limited';
  if (status === 400 || status === 401 || status === 403) return 'rejected';
  return 'unavailable';
}
