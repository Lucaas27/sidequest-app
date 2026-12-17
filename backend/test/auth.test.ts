import { SELF } from 'cloudflare:test';
import { afterEach, beforeAll, describe, expect, it } from 'vitest';
import { clearKeyCache, verifyBearer } from '../src/auth';
import worker from '../src/index';

const URL_A = 'https://project-a.supabase.test';
const ISS = `${URL_A}/auth/v1`;
const NOW = 1_800_000_000_000;

const enc = (value: unknown) => b64(new TextEncoder().encode(JSON.stringify(value)));
function b64(bytes: ArrayBuffer | Uint8Array): string {
  const arr = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  let s = '';
  for (const b of arr) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

interface Pair { privateKey: CryptoKey; jwk: JsonWebKey & { kid: string; alg: string } }
let es: Pair; let rs: Pair; let other: Pair;

async function ecPair(kid: string): Promise<Pair> {
  const k = (await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])) as CryptoKeyPair;
  return { privateKey: k.privateKey, jwk: { ...((await crypto.subtle.exportKey('jwk', k.publicKey)) as JsonWebKey), kid, alg: 'ES256' } };
}
async function rsaPair(kid: string): Promise<Pair> {
  const k = (await crypto.subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify'])) as CryptoKeyPair;
  return { privateKey: k.privateKey, jwk: { ...((await crypto.subtle.exportKey('jwk', k.publicKey)) as JsonWebKey), kid, alg: 'RS256' } };
}

beforeAll(async () => {
  es = await ecPair('es-1');
  rs = await rsaPair('rs-1');
  other = await ecPair('es-1'); // same kid, different key: a forged signature
});
afterEach(() => clearKeyCache());

const goodClaims = () => ({ iss: ISS, aud: 'authenticated', sub: 'user-123', exp: NOW / 1000 + 600, iat: NOW / 1000 - 10 });

async function token(pair: Pair, claims: Record<string, unknown> = goodClaims(), header: Record<string, unknown> = {}): Promise<string> {
  const alg = pair.jwk.alg;
  const head = enc({ alg, typ: 'JWT', kid: pair.jwk.kid, ...header });
  const input = `${head}.${enc(claims)}`;
  const params = alg === 'ES256' ? { name: 'ECDSA', hash: 'SHA-256' } : { name: 'RSASSA-PKCS1-v1_5' };
  const sig = await crypto.subtle.sign(params, pair.privateKey, new TextEncoder().encode(input));
  return `${input}.${b64(sig)}`;
}

function jwks(...pairs: Pair[]) {
  const calls: string[] = [];
  const fetcher = async (url: string) => {
    calls.push(url);
    return new Response(JSON.stringify({ keys: pairs.map((p) => p.jwk) }), { status: 200 });
  };
  return { fetcher, calls };
}

const check = (authorization: string | null, f = jwks(es, rs), url: string | undefined = URL_A) =>
  verifyBearer(authorization, url, { fetcher: f.fetcher, now: NOW });

describe('verifyBearer', () => {
  it('accepts a valid ES256 token and a valid RS256 token', async () => {
    expect(await check(`Bearer ${await token(es)}`)).toEqual({ ok: true, sub: 'user-123' });
    expect(await check(`Bearer ${await token(rs)}`)).toEqual({ ok: true, sub: 'user-123' });
  });

  it('asks the project JWKS address and keeps keys for a while', async () => {
    const f = jwks(es);
    await check(`Bearer ${await token(es)}`, f);
    await check(`Bearer ${await token(es)}`, f);
    expect(f.calls).toEqual([`${URL_A}/auth/v1/.well-known/jwks.json`]);
  });

  it('accepts a project address with a trailing slash', async () => {
    expect((await check(`Bearer ${await token(es)}`, jwks(es), `${URL_A}/`)).ok).toBe(true);
  });

  const refused: Array<[string, () => Promise<string | null>]> = [
    ['no header', async () => null],
    ['not a Bearer header', async () => `Basic ${await token(es)}`],
    ['garbage', async () => 'Bearer not.a.jwt'],
    ['bad signature', async () => `Bearer ${await token(other)}`],
    ['expired', async () => `Bearer ${await token(es, { ...goodClaims(), exp: NOW / 1000 - 1 })}`],
    ['not yet valid', async () => `Bearer ${await token(es, { ...goodClaims(), nbf: NOW / 1000 + 60 })}`],
    ['no expiry', async () => `Bearer ${await token(es, { iss: ISS, aud: 'authenticated', sub: 'u' })}`],
    ['other project issuer', async () => `Bearer ${await token(es, { ...goodClaims(), iss: 'https://other.supabase.test/auth/v1' })}`],
    ['wrong audience', async () => `Bearer ${await token(es, { ...goodClaims(), aud: 'anon' })}`],
    ['no subject', async () => `Bearer ${await token(es, { ...goodClaims(), sub: undefined })}`],
    ['unknown kid', async () => `Bearer ${await token(es, goodClaims(), { kid: 'nope' })}`],
    ['no kid', async () => `Bearer ${await token(es, goodClaims(), { kid: undefined })}`],
    ['HS256', async () => `Bearer ${enc({ alg: 'HS256', typ: 'JWT', kid: 'es-1' })}.${enc(goodClaims())}.${b64(new Uint8Array(32))}`],
    ['alg none', async () => `Bearer ${enc({ alg: 'none', typ: 'JWT', kid: 'es-1' })}.${enc(goodClaims())}.`],
    ['alg swapped to RS256 on an EC key', async () => `Bearer ${await token(es, goodClaims(), { alg: 'RS256' })}`],
  ];
  for (const [name, make] of refused) {
    it(`refuses: ${name}`, async () => {
      expect(await check(await make())).toEqual({ ok: false, reason: 'unauthorized' });
    });
  }

  it('refuses when the key list cannot be fetched', async () => {
    const down = { calls: [] as string[], fetcher: async () => new Response('', { status: 500 }) };
    expect((await check(`Bearer ${await token(es)}`, down)).ok).toBe(false);
  });

  it('reports not configured when the address is unset or empty', async () => {
    expect(await verifyBearer(`Bearer ${await token(es)}`, undefined, { fetcher: jwks(es).fetcher, now: NOW })).toEqual({ ok: false, reason: 'not_configured' });
    expect(await check(null, jwks(es), '')).toEqual({ ok: false, reason: 'not_configured' });
  });
});

describe('/v1/me route guard', () => {
  const ctx = { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext;
  const run = async (path: string, init: RequestInit = {}, supabase: string | undefined = URL_A) => {
    const original = globalThis.fetch;
    globalThis.fetch = (async (input: RequestInfo | URL) =>
      String(input).endsWith('/jwks.json') ? new Response(JSON.stringify({ keys: [es.jwk] })) : new Response('', { status: 404 })) as typeof fetch;
    try {
      return await worker.fetch(new Request(`https://example.test${path}`, init), { API_VERSION: 't', SUPABASE_URL: supabase } as never, ctx);
    } finally {
      globalThis.fetch = original;
    }
  };

  it('refuses a request with no sign-in (through the deployed test worker, which has no project set)', async () => {
    const response = await SELF.fetch('https://example.test/v1/me');
    expect(response.status).toBe(503);
  });

  it('answers 401 without a token or with a fake one', async () => {
    for (const headers of [{}, { Authorization: 'Bearer abc.def.ghi' }]) {
      const response = await run('/v1/me', { headers });
      expect(response.status).toBe(401);
      expect(await response.json()).toEqual({ error: { code: 'unauthorized', message: 'Sign in to use this route' } });
    }
  });

  it('guards the other private routes too', async () => {
    for (const [method, path] of [['GET', '/v1/me/saved'], ['PUT', '/v1/me/saved/x'], ['DELETE', '/v1/me/saved/x'], ['GET', '/v1/me/preferences'], ['PUT', '/v1/me/devices/x']]) {
      expect((await run(path as string, { method: method as string })).status).toBe(401);
    }
  });

  describe('rate limits', () => {
    const deny = { limit: async () => ({ success: false }) };
    const allow = { limit: async () => ({ success: true }) };
    const good = async () => ({ headers: { Authorization: `Bearer ${await token(es, { ...goodClaims(), exp: Date.now() / 1000 + 600 })}` } });
    const runWith = async (limits: Record<string, unknown>, init: RequestInit) => {
      const original = globalThis.fetch;
      let jwksCalls = 0;
      globalThis.fetch = (async () => { jwksCalls += 1; return new Response(JSON.stringify({ keys: [es.jwk] })); }) as typeof fetch;
      try {
        const response = await worker.fetch(new Request('https://example.test/v1/me', init), { API_VERSION: 't', SUPABASE_URL: URL_A, ...limits } as never, ctx);
        return { response, jwksCalls };
      } finally {
        globalThis.fetch = original;
      }
    };

    it('answers 429 for a limited address before checking the token', async () => {
      const { response, jwksCalls } = await runWith({ RATE_LIMIT_PUBLIC: deny }, { headers: { Authorization: 'Bearer junk' } });
      expect(response.status).toBe(429);
      expect(response.headers.get('retry-after')).toBe('60');
      expect(await response.json()).toEqual({ error: { code: 'rate_limited', message: 'Too many requests; try again shortly' } });
      expect(jwksCalls).toBe(0);
    });

    it('answers 429 for a limited account, keyed by sub and never returning it', async () => {
      const keys: string[] = [];
      const spy = { limit: async ({ key }: { key: string }) => { keys.push(key); return { success: false }; } };
      const { response } = await runWith({ RATE_LIMIT_PUBLIC: allow, RATE_LIMIT_ACCOUNT: spy }, await good());
      expect(response.status).toBe(429);
      expect(keys).toEqual(['user-123']);
      expect(JSON.stringify([...response.headers]) + (await response.text())).not.toContain('user-123');
    });

    it('keeps 401 and 503 when limits allow, and passes with no bindings', async () => {
      expect((await runWith({ RATE_LIMIT_PUBLIC: allow, RATE_LIMIT_ACCOUNT: allow }, {})).response.status).toBe(401);
      expect((await runWith({}, await good())).response.status).toBe(200);
      const original = globalThis.fetch;
      const none = await worker.fetch(new Request('https://example.test/v1/me'), { API_VERSION: 't', RATE_LIMIT_PUBLIC: allow } as never, ctx);
      globalThis.fetch = original;
      expect(none.status).toBe(503);
    });

    it('does not use the account limit when the token is bad', async () => {
      const { response } = await runWith({ RATE_LIMIT_ACCOUNT: deny }, { headers: { Authorization: 'Bearer junk' } });
      expect(response.status).toBe(401);
    });
  });

  it('answers 200 with only signedIn for a valid token', async () => {
    const response = await run('/v1/me', { headers: { Authorization: `Bearer ${await token(es, { ...goodClaims(), exp: Date.now() / 1000 + 600 })}` } });
    expect(response.status).toBe(200);
    const text = await response.text();
    expect(JSON.parse(text)).toEqual({ signedIn: true });
    expect(text).not.toContain('user-123');
  });

  it('lets a signed-in request reach a planned route', async () => {
    const response = await run('/v1/me/devices/x', { method: 'PUT', headers: { Authorization: `Bearer ${await token(es, { ...goodClaims(), exp: Date.now() / 1000 + 600 })}` } });
    expect(response.status).toBe(501);
  });

  it('answers 503 when no project address is set', async () => {
    const response = await run('/v1/me', {}, '');
    expect(response.status).toBe(503);
    expect(((await response.json()) as { error: { code: string } }).error.code).toBe('auth_not_configured');
  });

  it('keeps public routes open without any sign-in', async () => {
    expect((await run('/v1/health')).status).toBe(200);
    expect((await run('/v1/config')).status).toBe(200);
    expect((await SELF.fetch('https://example.test/v1/health')).status).toBe(200);
  });
});
