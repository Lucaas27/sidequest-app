// Cloudflare's rate limit binding (see wrangler.toml). Declared here so the code does not
// depend on which version of the generated types is installed.
export interface RateLimiter {
  limit(options: { key: string }): Promise<{ success: boolean }>;
}

export type RateLimitVerdict = 'allowed' | 'limited';

/** A missing binding or any error from it allows the request: the limit must never take the API down. */
export async function checkRateLimit(limiter: RateLimiter | undefined, key: string): Promise<RateLimitVerdict> {
  if (!limiter) return 'allowed';
  try {
    const { success } = await limiter.limit({ key });
    return success ? 'allowed' : 'limited';
  } catch {
    return 'allowed';
  }
}
