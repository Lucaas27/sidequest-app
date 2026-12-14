// Checks a Supabase sign-in token (a JWT) with WebCrypto only. No npm package.
// Only ES256 and RS256 are accepted, so 'none' and HS256 tokens are always refused.
// The verified `sub` is returned for the Worker's own use and must never be sent
// back to the app or written to a log.

export type AuthResult =
  | { ok: true; sub: string }
  | { ok: false; reason: 'not_configured' | 'unauthorized' };

type Fetcher = (input: string) => Promise<Response>;

interface Jwk {
  kty?: string;
  kid?: string;
  alg?: string;
  use?: string;
  crv?: string;
  [key: string]: unknown;
}

const AUDIENCE = 'authenticated';
const CACHE_MS = 5 * 60 * 1000;
const FETCH_TIMEOUT_MS = 3000;

const cache = new Map<string, { keys: Jwk[]; at: number }>();

/** Forgets the stored keys. Tests use this to start clean. */
export function clearKeyCache(): void {
  cache.clear();
}

function base64UrlToBytes(value: string): Uint8Array<ArrayBuffer> | null {
  if (!/^[A-Za-z0-9_-]*$/.test(value)) return null;
  try {
    const binary = atob(value.replace(/-/g, '+').replace(/_/g, '/'));
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i += 1) bytes[i] = binary.charCodeAt(i);
    return bytes;
  } catch {
    return null;
  }
}

function parseJson(bytes: Uint8Array | null): Record<string, unknown> | null {
  if (!bytes) return null;
  try {
    const value: unknown = JSON.parse(new TextDecoder().decode(bytes));
    return value !== null && typeof value === 'object' && !Array.isArray(value) ? (value as Record<string, unknown>) : null;
  } catch {
    return null;
  }
}

export function baseUrl(supabaseUrl: string): string {
  return supabaseUrl.trim().replace(/\/+$/, '');
}

async function loadKeys(supabaseUrl: string, fetcher: Fetcher, now: number, force: boolean): Promise<Jwk[]> {
  const url = `${baseUrl(supabaseUrl)}/auth/v1/.well-known/jwks.json`;
  const hit = cache.get(url);
  if (hit && !force && now - hit.at < CACHE_MS) return hit.keys;
  try {
    const response = await fetcher(url);
    if (!response.ok) return hit?.keys ?? [];
    const body = (await response.json()) as { keys?: unknown };
    const keys = Array.isArray(body.keys) ? (body.keys as Jwk[]) : [];
    cache.set(url, { keys, at: now });
    return keys;
  } catch {
    return hit?.keys ?? [];
  }
}

function algorithmFor(alg: string, jwk: Jwk): { import: { name: string; hash?: string; namedCurve?: string }; verify: { name: string; hash?: string } } | null {
  if (alg === 'ES256' && jwk.kty === 'EC' && jwk.crv === 'P-256') {
    return { import: { name: 'ECDSA', namedCurve: 'P-256' }, verify: { name: 'ECDSA', hash: 'SHA-256' } };
  }
  if (alg === 'RS256' && jwk.kty === 'RSA') {
    return { import: { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, verify: { name: 'RSASSA-PKCS1-v1_5' } };
  }
  return null;
}

export async function verifyBearer(
  authorization: string | null,
  supabaseUrl: string | undefined,
  options: { fetcher?: Fetcher; now?: number } = {},
): Promise<AuthResult> {
  if (!supabaseUrl || !supabaseUrl.trim()) return { ok: false, reason: 'not_configured' };
  const fail: AuthResult = { ok: false, reason: 'unauthorized' };
  const match = /^Bearer ([^\s]+)$/.exec(authorization ?? '');
  if (!match) return fail;
  const parts = (match[1] as string).split('.');
  if (parts.length !== 3) return fail;
  const [headerPart, payloadPart, signaturePart] = parts as [string, string, string];

  const header = parseJson(base64UrlToBytes(headerPart));
  const payload = parseJson(base64UrlToBytes(payloadPart));
  const signature = base64UrlToBytes(signaturePart);
  if (!header || !payload || !signature) return fail;
  const alg = header.alg;
  const kid = header.kid;
  if ((alg !== 'ES256' && alg !== 'RS256') || typeof kid !== 'string' || !kid) return fail;

  const nowMs = options.now ?? Date.now();
  const fetcher: Fetcher = options.fetcher ?? ((input) => globalThis.fetch(input, { signal: AbortSignal.timeout(FETCH_TIMEOUT_MS) }));

  let jwk = (await loadKeys(supabaseUrl, fetcher, nowMs, false)).find((key) => key.kid === kid);
  // A new key may have been rotated in since the last fetch: look once more.
  if (!jwk) jwk = (await loadKeys(supabaseUrl, fetcher, nowMs, true)).find((key) => key.kid === kid);
  if (!jwk) return fail;
  const algorithm = algorithmFor(alg, jwk);
  if (!algorithm) return fail;

  let valid = false;
  try {
    const { kid: _k, alg: _a, use: _u, ...material } = jwk;
    const key = await crypto.subtle.importKey('jwk', material as JsonWebKey, algorithm.import, false, ['verify']);
    const signed = new TextEncoder().encode(`${headerPart}.${payloadPart}`);
    valid = await crypto.subtle.verify(algorithm.verify, key, signature, signed);
  } catch {
    return fail;
  }
  if (!valid) return fail;

  const nowSeconds = nowMs / 1000;
  const { iss, aud, exp, nbf, sub } = payload;
  if (iss !== `${baseUrl(supabaseUrl)}/auth/v1`) return fail;
  if (aud !== AUDIENCE && !(Array.isArray(aud) && aud.includes(AUDIENCE))) return fail;
  if (typeof exp !== 'number' || !Number.isFinite(exp) || exp <= nowSeconds) return fail;
  if (nbf !== undefined && (typeof nbf !== 'number' || nbf > nowSeconds)) return fail;
  if (typeof sub !== 'string' || !sub) return fail;
  return { ok: true, sub };
}
