import { afterEach, beforeAll, describe, expect, it } from 'vitest';
import { clearKeyCache } from '../src/auth';
import worker from '../src/index';
import { validateAgainstContract } from './support/contract';

const URL_A = 'https://project-a.supabase.test';
const PUBLISHABLE = 'sb_publishable_test_key';
const SERVICE = 'sb_secret_should_never_be_sent';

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

interface Seen { url: string; headers: Record<string, string>; body: unknown }
interface Stored { data: Record<string, unknown>; changed_at: string }

// A fake PostgREST that answers only with the token's own user row, like row level security.
function fakeSupabase(initial: Record<string, Stored> = {}, status = 200) {
  const rows = initial;
  const seen: Seen[] = [];
  const handler = async (input: RequestInfo | URL, init?: RequestInit): Promise<Response> => {
    const url = String(input);
    if (url.endsWith('/jwks.json')) return new Response(JSON.stringify({ keys: [jwk] }));
    const headers = Object.fromEntries(new Headers(init?.headers).entries());
    const body = init?.body ? JSON.parse(String(init.body)) : undefined;
    seen.push({ url, headers, body });
    if (status !== 200) return new Response('secret database detail', { status });
    const bearer = (headers.authorization ?? '').replace('Bearer ', '');
    if (headers.apikey !== PUBLISHABLE || !bearer) return new Response('', { status: 401 });
    const sub = JSON.parse(atob((bearer.split('.')[1] ?? '').replace(/-/g, '+').replace(/_/g, '/'))).sub as string;
    if (url.includes('/rest/v1/user_preferences')) return new Response(JSON.stringify(rows[sub] ? [rows[sub]] : []));
    if (url.endsWith('/rest/v1/rpc/apply_preferences')) {
      const b = body as { p_data: Stored['data']; p_changed_at: string };
      const current = rows[sub];
      if (!current || Date.parse(b.p_changed_at) > Date.parse(current.changed_at)) rows[sub] = { data: b.p_data, changed_at: b.p_changed_at };
      return new Response(JSON.stringify(rows[sub]));
    }
    return new Response('', { status: 404 });
  };
  return { handler, seen, rows };
}

const ctx = { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext;
const baseEnv = { API_VERSION: 't', SUPABASE_URL: URL_A, SUPABASE_PUBLISHABLE_KEY: PUBLISHABLE, SUPABASE_SERVICE_ROLE_KEY: SERVICE };

async function call(fake: ReturnType<typeof fakeSupabase>, sub: string | null, method: string, body?: unknown, env: Record<string, unknown> = baseEnv, raw?: string) {
  const original = globalThis.fetch;
  globalThis.fetch = fake.handler as typeof fetch;
  try {
    const token = sub ? await tokenFor(sub) : null;
    const response = await worker.fetch(
      new Request('https://example.test/v1/me/preferences', {
        method,
        headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), 'content-type': 'application/json' },
        ...(raw !== undefined ? { body: raw } : body === undefined ? {} : { body: JSON.stringify(body) }),
      }),
      env as never,
      ctx,
    );
    return { response, token };
  } finally {
    globalThis.fetch = original;
  }
}

const T1 = new Date(Date.now() - 2 * 3600 * 1000).toISOString();
const T2 = new Date(Date.now() - 3600 * 1000).toISOString();
const prefs = (over: Record<string, unknown> = {}) => ({ locationServices: true, moods: ['chill', 'active'], maxPrice: 20, maxDistance: null, currency: 'GBP', distanceUnit: 'km', ...over });

describe('GET /v1/me/preferences', () => {
  it("returns only the caller's own preferences", async () => {
    const fake = fakeSupabase({ alice: { data: prefs(), changed_at: T1 }, bob: { data: prefs({ moods: ['secret-bob'] }), changed_at: T2 } });
    const a = await call(fake, 'alice', 'GET');
    expect(a.response.status).toBe(200);
    const body = await a.response.json();
    expect(validateAgainstContract('StoredPreferences', body)).toEqual([]);
    expect(body).toEqual({ preferences: prefs(), changedAt: T1 });
    expect(JSON.stringify(body)).not.toContain('secret-bob');
  });

  it('answers 200 with null when nothing is stored', async () => {
    const { response } = await call(fakeSupabase(), 'carol', 'GET');
    expect(response.status).toBe(200);
    const body = await response.json();
    expect(body).toEqual({ preferences: null });
    expect(validateAgainstContract('StoredPreferences', body)).toEqual([]);
  });

  it('forwards the caller token and publishable key and no other key', async () => {
    const fake = fakeSupabase();
    const { token } = await call(fake, 'alice', 'GET');
    const sent = fake.seen[0]!;
    expect(sent.url.startsWith(`${URL_A}/rest/v1/user_preferences`)).toBe(true);
    expect(sent.headers.authorization).toBe(`Bearer ${token}`);
    expect(sent.headers.apikey).toBe(PUBLISHABLE);
    expect(JSON.stringify(fake.seen)).not.toContain(SERVICE);
  });
});

describe('PUT /v1/me/preferences', () => {
  it('stores and returns the preferences, sending the caller token to the database function', async () => {
    const fake = fakeSupabase();
    const { response, token } = await call(fake, 'alice', 'PUT', { preferences: prefs(), changedAt: T1 });
    expect(response.status).toBe(200);
    const body = await response.json();
    expect(validateAgainstContract('StoredPreferences', body)).toEqual([]);
    expect(body).toEqual({ preferences: prefs(), changedAt: T1 });
    expect(fake.seen[0]!.url).toBe(`${URL_A}/rest/v1/rpc/apply_preferences`);
    expect(fake.seen[0]!.body).toEqual({ p_data: prefs(), p_changed_at: T1 });
    expect(fake.seen[0]!.headers.authorization).toBe(`Bearer ${token}`);
    expect(JSON.stringify(fake.seen)).not.toContain(SERVICE);
  });

  it("writes only the caller's row", async () => {
    const fake = fakeSupabase({ alice: { data: prefs(), changed_at: T1 } });
    await call(fake, 'bob', 'PUT', { preferences: prefs({ moods: [] }), changedAt: T2 });
    expect(fake.rows.alice).toEqual({ data: prefs(), changed_at: T1 });
    expect(fake.rows.bob!.data.moods).toEqual([]);
  });

  it('keeps the newer stored preferences when the change is older', async () => {
    const fake = fakeSupabase({ alice: { data: prefs({ moods: ['new'] }), changed_at: T2 } });
    const { response } = await call(fake, 'alice', 'PUT', { preferences: prefs({ moods: ['old'] }), changedAt: T1 });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ preferences: prefs({ moods: ['new'] }), changedAt: T2 });
    expect(fake.rows.alice!.data.moods).toEqual(['new']);
  });

  it('accepts null limits and zero', async () => {
    const { response } = await call(fakeSupabase(), 'alice', 'PUT', { preferences: prefs({ maxPrice: 0, maxDistance: 0 }), changedAt: T1 });
    expect(response.status).toBe(200);
  });

  const missing = (key: string) => {
    const p: Record<string, unknown> = prefs();
    delete p[key];
    return p;
  };
  it.each([
    ['missing changedAt', { preferences: prefs() }],
    ['bad changedAt', { preferences: prefs(), changedAt: 'yesterday' }],
    ['changedAt far ahead', { preferences: prefs(), changedAt: new Date(Date.now() + 3600e3).toISOString() }],
    ['missing preferences', { changedAt: T1 }],
    ['preferences not an object', { preferences: 'x', changedAt: T1 }],
    ['preferences is an array', { preferences: [], changedAt: T1 }],
    ['unknown preference field', { preferences: prefs({ weekendEventAlerts: true }), changedAt: T1 }],
    ['unknown body field', { preferences: prefs(), changedAt: T1, extra: 1 }],
    ['missing locationServices', { preferences: missing('locationServices'), changedAt: T1 }],
    ['missing maxPrice', { preferences: missing('maxPrice'), changedAt: T1 }],
    ['locationServices not boolean', { preferences: prefs({ locationServices: 'yes' }), changedAt: T1 }],
    ['moods not an array', { preferences: prefs({ moods: 'chill' }), changedAt: T1 }],
    ['mood not a string', { preferences: prefs({ moods: [1] }), changedAt: T1 }],
    ['21 moods', { preferences: prefs({ moods: Array.from({ length: 21 }, (_, i) => `m${i}`) }), changedAt: T1 }],
    ['negative price', { preferences: prefs({ maxPrice: -1 }), changedAt: T1 }],
    ['price as text', { preferences: prefs({ maxPrice: '5' }), changedAt: T1 }],
    ['negative distance', { preferences: prefs({ maxDistance: -0.5 }), changedAt: T1 }],
    ['empty currency', { preferences: prefs({ currency: '' }), changedAt: T1 }],
    ['distanceUnit not a string', { preferences: prefs({ distanceUnit: 3 }), changedAt: T1 }],
  ])('answers 400 for %s without calling the database', async (_name, body) => {
    const fake = fakeSupabase();
    const { response } = await call(fake, 'alice', 'PUT', body);
    expect(response.status).toBe(400);
    const json = await response.json();
    expect(validateAgainstContract('Error', json)).toEqual([]);
    expect(json).toMatchObject({ error: { code: 'bad_request' } });
    expect(fake.seen.filter((s) => s.url.includes('/rest/v1'))).toEqual([]);
  });

  it('answers 400 for a body that is not JSON, and for 21 moods at exactly the limit plus one only', async () => {
    const fake = fakeSupabase();
    expect((await call(fake, 'alice', 'PUT', undefined, baseEnv, '{nope')).response.status).toBe(400);
    const twenty = Array.from({ length: 20 }, (_, i) => `m${i}`);
    expect((await call(fake, 'alice', 'PUT', { preferences: prefs({ moods: twenty }), changedAt: T1 })).response.status).toBe(200);
  });
});

describe('guards and failures', () => {
  it('answers 405 for other methods', async () => {
    expect((await call(fakeSupabase(), 'alice', 'DELETE')).response.status).toBe(405);
  });

  it('answers 401 without a token and never calls the database', async () => {
    const fake = fakeSupabase();
    const { response } = await call(fake, null, 'GET');
    expect(response.status).toBe(401);
    expect(fake.seen.filter((s) => s.url.includes('/rest/v1'))).toEqual([]);
  });

  it('answers 401 when Supabase refuses the token', async () => {
    const { response } = await call(fakeSupabase({}, 401), 'alice', 'GET');
    expect(response.status).toBe(401);
  });

  it('answers 503 sync_not_configured without the publishable key', async () => {
    const fake = fakeSupabase();
    for (const [method, body] of [['GET', undefined], ['PUT', { preferences: prefs(), changedAt: T1 }]] as const) {
      const { response } = await call(fake, 'alice', method, body, { API_VERSION: 't', SUPABASE_URL: URL_A });
      expect(response.status).toBe(503);
      const json = await response.json();
      expect(validateAgainstContract('Error', json)).toEqual([]);
      expect(json).toMatchObject({ error: { code: 'sync_not_configured' } });
    }
    expect(fake.seen.filter((s) => s.url.includes('/rest/v1'))).toEqual([]);
  });

  it('answers 502 internal without database text when the database fails', async () => {
    for (const [method, body] of [['GET', undefined], ['PUT', { preferences: prefs(), changedAt: T1 }]] as const) {
      const { response } = await call(fakeSupabase({}, 500), 'alice', method, body);
      expect(response.status).toBe(502);
      const text = await response.text();
      expect(text).not.toContain('secret database detail');
      expect(JSON.parse(text)).toMatchObject({ error: { code: 'internal' } });
    }
  });
});
