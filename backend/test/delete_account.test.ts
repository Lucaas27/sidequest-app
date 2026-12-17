import { afterEach, beforeAll, describe, expect, it } from 'vitest';
import { clearKeyCache } from '../src/auth';
import worker from '../src/index';

const URL_A = 'https://project-a.supabase.test';
const PUBLISHABLE = 'sb_publishable_test_key';

const b64 = (bytes: ArrayBuffer | Uint8Array) => {
  const arr = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  let s = '';
  for (const b of arr) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
};
const enc = (value: unknown) => b64(new TextEncoder().encode(JSON.stringify(value)));

let pair: CryptoKeyPair;
let jwk: JsonWebKey & { kid: string; alg: string };
beforeAll(async () => {
  pair = (await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])) as CryptoKeyPair;
  jwk = { ...((await crypto.subtle.exportKey('jwk', pair.publicKey)) as JsonWebKey), kid: 'k1', alg: 'ES256' } as typeof jwk;
});
afterEach(() => clearKeyCache());

async function tokenFor(sub: string): Promise<string> {
  const input = `${enc({ alg: 'ES256', typ: 'JWT', kid: 'k1' })}.${enc({ iss: `${URL_A}/auth/v1`, aud: 'authenticated', sub, exp: Date.now() / 1000 + 600, iat: Date.now() / 1000 - 10 })}`;
  const sig = await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, pair.privateKey, new TextEncoder().encode(input));
  return `${input}.${b64(sig)}`;
}

// A fake PostgREST holding rows for two accounts. The function only touches the token's own rows, like auth.uid().
function fakeSupabase(status = 200, emptyBody: 'empty' | 'null' = 'empty') {
  const saved: Record<string, string[]> = { alice: ['a1', 'a2'], bob: ['b1'] };
  const prefs: Record<string, string> = { alice: 'alice-prefs', bob: 'bob-prefs' };
  const identities = new Set(['alice', 'bob']);
  const seen: string[] = [];
  const handler = async (input: RequestInfo | URL, init?: RequestInit): Promise<Response> => {
    const url = String(input);
    if (url.endsWith('/jwks.json')) return new Response(JSON.stringify({ keys: [jwk] }));
    seen.push(`${init?.method} ${url}`);
    if (status !== 200) return new Response('secret database detail', { status });
    const bearer = new Headers(init?.headers).get('authorization')?.replace('Bearer ', '') ?? '';
    if (!bearer) return new Response('', { status: 401 });
    const sub = JSON.parse(atob((bearer.split('.')[1] ?? '').replace(/-/g, '+').replace(/_/g, '/'))).sub as string;
    if (url.endsWith('/rest/v1/rpc/delete_my_account')) {
      delete saved[sub];
      delete prefs[sub];
      identities.delete(sub);
      return emptyBody === 'null' ? new Response('null') : new Response(null, { status: 204 });
    }
    return new Response('', { status: 404 });
  };
  return { handler, seen, saved, prefs, identities };
}

const ctx = { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext;
const baseEnv = { API_VERSION: 't', SUPABASE_URL: URL_A, SUPABASE_PUBLISHABLE_KEY: PUBLISHABLE };

async function del(fake: ReturnType<typeof fakeSupabase>, sub: string | null, env: Record<string, unknown> = baseEnv, method = 'DELETE') {
  const original = globalThis.fetch;
  globalThis.fetch = fake.handler as typeof fetch;
  try {
    const token = sub ? await tokenFor(sub) : null;
    return await worker.fetch(new Request('https://example.test/v1/me', { method, headers: token ? { Authorization: `Bearer ${token}` } : {} }), env as never, ctx);
  } finally {
    globalThis.fetch = original;
  }
}

describe('DELETE /v1/me', () => {
  for (const kind of ['empty', 'null'] as const) {
    it(`answers 204 with no body and removes only the caller's data (${kind} database answer)`, async () => {
      const fake = fakeSupabase(200, kind);
      const response = await del(fake, 'alice');
      expect(response.status).toBe(204);
      expect(await response.text()).toBe('');
      expect(fake.saved).toEqual({ bob: ['b1'] });
      expect(fake.prefs).toEqual({ bob: 'bob-prefs' });
      expect([...fake.identities]).toEqual(['bob']);
      expect(fake.seen).toEqual([`POST ${URL_A}/rest/v1/rpc/delete_my_account`]);
    });
  }

  it('leaves everything alone when the other account deletes theirs', async () => {
    const fake = fakeSupabase();
    expect((await del(fake, 'bob')).status).toBe(204);
    expect(fake.saved).toEqual({ alice: ['a1', 'a2'] });
    expect([...fake.identities]).toEqual(['alice']);
  });

  it('answers 401 without a token and calls no database', async () => {
    const fake = fakeSupabase();
    expect((await del(fake, null)).status).toBe(401);
    expect(fake.seen).toEqual([]);
    expect(fake.identities.size).toBe(2);
  });

  it('answers 503 sync_not_configured without the publishable key', async () => {
    const fake = fakeSupabase();
    const response = await del(fake, 'alice', { API_VERSION: 't', SUPABASE_URL: URL_A });
    expect(response.status).toBe(503);
    expect(((await response.json()) as { error: { code: string } }).error.code).toBe('sync_not_configured');
    expect(fake.identities.size).toBe(2);
  });

  it('answers 502 with no database text when the database fails', async () => {
    const response = await del(fakeSupabase(500), 'alice');
    expect(response.status).toBe(502);
    const text = await response.text();
    expect(text).not.toContain('secret database detail');
    expect(text).not.toContain('alice');
  });

  it('answers 401 when the database refuses the token', async () => {
    expect((await del(fakeSupabase(401), 'alice')).status).toBe(401);
  });

  it('keeps the address and account limits', async () => {
    const deny = { limit: async () => ({ success: false }) };
    const allow = { limit: async () => ({ success: true }) };
    for (const limits of [{ RATE_LIMIT_PUBLIC: deny }, { RATE_LIMIT_PUBLIC: allow, RATE_LIMIT_ACCOUNT: deny }]) {
      const fake = fakeSupabase();
      const response = await del(fake, 'alice', { ...baseEnv, ...limits });
      expect(response.status).toBe(429);
      expect(fake.identities.size).toBe(2);
    }
  });

  it('still answers 405 for other methods and keeps GET', async () => {
    expect((await del(fakeSupabase(), 'alice', baseEnv, 'POST')).status).toBe(405);
    const get = await del(fakeSupabase(), 'alice', baseEnv, 'GET');
    expect(await get.json()).toEqual({ signedIn: true });
  });
});
