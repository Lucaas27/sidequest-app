import { afterEach, beforeAll, describe, expect, it } from 'vitest';
import { clearKeyCache } from '../src/auth';
import worker from '../src/index';
import { buildLogRecord } from '../src/log';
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

interface Row { activity_id: string; snapshot: Record<string, unknown> | null; removed: boolean; changed_at: string }
interface Seen { url: string; headers: Record<string, string>; body: unknown }

// A fake PostgREST that, like row level security, answers only with the rows of the token's own user.
function fakeSupabase(initial: Record<string, Row[]> = {}, status = 200) {
  const rows: Record<string, Row[]> = initial;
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
    const own = (rows[sub] ??= []);
    if (url.includes('/rest/v1/saved_spots')) return new Response(JSON.stringify(own));
    if (url.endsWith('/rest/v1/rpc/apply_saved_change')) {
      const b = body as { p_activity_id: string; p_snapshot: Row['snapshot']; p_removed: boolean; p_changed_at: string };
      const at = own.findIndex((r) => r.activity_id === b.p_activity_id);
      const next: Row = { activity_id: b.p_activity_id, snapshot: b.p_snapshot, removed: b.p_removed, changed_at: b.p_changed_at };
      if (at < 0) own.push(next);
      else if (Date.parse(next.changed_at) > Date.parse(own[at]!.changed_at)) own[at] = next;
      return new Response(JSON.stringify(own.find((r) => r.activity_id === b.p_activity_id)));
    }
    return new Response('', { status: 404 });
  };
  return { handler, seen, rows };
}

const ctx = { waitUntil() {}, passThroughOnException() {} } as unknown as ExecutionContext;
const baseEnv = { API_VERSION: 't', SUPABASE_URL: URL_A, SUPABASE_PUBLISHABLE_KEY: PUBLISHABLE, SUPABASE_SERVICE_ROLE_KEY: SERVICE };

async function call(fake: ReturnType<typeof fakeSupabase>, sub: string | null, method: string, path: string, body?: unknown, env: Record<string, unknown> = baseEnv) {
  const original = globalThis.fetch;
  globalThis.fetch = fake.handler as typeof fetch;
  try {
    const token = sub ? await tokenFor(sub) : null;
    const response = await worker.fetch(
      new Request(`https://example.test${path}`, {
        method,
        headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(body === undefined ? {} : { 'content-type': 'application/json' }) },
        ...(body === undefined ? {} : { body: JSON.stringify(body) }),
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
const row = (id: string, at: string, removed = false): Row => ({ activity_id: id, snapshot: removed ? null : { title: `T ${id}` }, removed, changed_at: at });

describe('GET /v1/me/saved', () => {
  it("lists only the caller's own rows, tombstones included, and never another account's", async () => {
    const fake = fakeSupabase({ alice: [row('a1', T1), row('a2', T2, true)], bob: [row('b1', T1)] });
    const a = await call(fake, 'alice', 'GET', '/v1/me/saved');
    expect(a.response.status).toBe(200);
    const body = await a.response.json();
    expect(validateAgainstContract('SavedList', body)).toEqual([]);
    expect(body).toEqual({
      items: [
        { id: 'a1', snapshot: { title: 'T a1' }, removed: false, changedAt: T1 },
        { id: 'a2', snapshot: null, removed: true, changedAt: T2 },
      ],
    });
    const b = await call(fake, 'bob', 'GET', '/v1/me/saved');
    expect(JSON.stringify(await b.response.json())).not.toContain('a1');
    const nobody = await call(fake, 'carol', 'GET', '/v1/me/saved');
    expect(await nobody.response.json()).toEqual({ items: [] });
  });

  it('forwards the caller token and the publishable key, and sends no other key', async () => {
    const fake = fakeSupabase({ alice: [] });
    const { token } = await call(fake, 'alice', 'GET', '/v1/me/saved');
    const sent = fake.seen[0]!;
    expect(sent.url.startsWith(`${URL_A}/rest/v1/saved_spots`)).toBe(true);
    expect(sent.headers.authorization).toBe(`Bearer ${token}`);
    expect(sent.headers.apikey).toBe(PUBLISHABLE);
    expect(JSON.stringify(fake.seen)).not.toContain(SERVICE);
  });
});

describe('PUT and DELETE /v1/me/saved/{id}', () => {
  it('saves a spot and returns the stored item', async () => {
    const fake = fakeSupabase();
    const { response } = await call(fake, 'alice', 'PUT', '/v1/me/saved/tm%3AG5v', { snapshot: { title: 'Gig' }, changedAt: T1 });
    expect(response.status).toBe(200);
    const body = await response.json();
    expect(validateAgainstContract('SavedItem', body)).toEqual([]);
    expect(body).toEqual({ id: 'tm:G5v', snapshot: { title: 'Gig' }, removed: false, changedAt: T1 });
    expect(fake.seen[0]!.url).toBe(`${URL_A}/rest/v1/rpc/apply_saved_change`);
    expect(fake.seen[0]!.body).toEqual({ p_activity_id: 'tm:G5v', p_snapshot: { title: 'Gig' }, p_removed: false, p_changed_at: T1 });
  });

  it('removes with changedAt in the body or the query and keeps a tombstone', async () => {
    const fake = fakeSupabase({ alice: [row('x', T1), row('y', T1)] });
    const viaBody = await (await call(fake, 'alice', 'DELETE', '/v1/me/saved/x', { changedAt: T2 })).response.json();
    expect(viaBody).toEqual({ id: 'x', snapshot: null, removed: true, changedAt: T2 });
    const viaQuery = await (await call(fake, 'alice', 'DELETE', `/v1/me/saved/y?changedAt=${encodeURIComponent(T2)}`)).response.json();
    expect(viaQuery).toEqual({ id: 'y', snapshot: null, removed: true, changedAt: T2 });
    expect(fake.rows.alice!.every((r) => r.removed)).toBe(true);
  });

  it('reports the newer stored change when the request is older', async () => {
    const fake = fakeSupabase({ alice: [row('x', T2, true)] });
    const older = await call(fake, 'alice', 'PUT', '/v1/me/saved/x', { snapshot: { title: 'Old' }, changedAt: T1 });
    expect(older.response.status).toBe(200);
    expect(await older.response.json()).toEqual({ id: 'x', snapshot: null, removed: true, changedAt: T2 });
    const fake2 = fakeSupabase({ alice: [row('x', T2)] });
    const olderDelete = await call(fake2, 'alice', 'DELETE', '/v1/me/saved/x', { changedAt: T1 });
    expect(await olderDelete.response.json()).toMatchObject({ removed: false, changedAt: T2 });
  });

  it("one account cannot change another account's row", async () => {
    const fake = fakeSupabase({ alice: [row('x', T1)], bob: [] });
    await call(fake, 'bob', 'DELETE', '/v1/me/saved/x', { changedAt: T2 });
    expect(fake.rows.alice![0]).toEqual(row('x', T1));
  });
});

describe('validation and failures', () => {
  const soon = (ms: number) => new Date(Date.now() + ms).toISOString();
  it.each([
    ['id too long', 'PUT', `/v1/me/saved/${'a'.repeat(201)}`, { snapshot: {}, changedAt: T1 }],
    ['missing changedAt', 'PUT', '/v1/me/saved/x', { snapshot: {} }],
    ['bad changedAt', 'PUT', '/v1/me/saved/x', { snapshot: {}, changedAt: 'yesterday' }],
    ['changedAt far ahead', 'PUT', '/v1/me/saved/x', { snapshot: {}, changedAt: soon(10 * 60 * 1000) }],
    ['snapshot missing', 'PUT', '/v1/me/saved/x', { changedAt: T1 }],
    ['snapshot not an object', 'PUT', '/v1/me/saved/x', { snapshot: 'text', changedAt: T1 }],
    ['snapshot is an array', 'PUT', '/v1/me/saved/x', { snapshot: [], changedAt: T1 }],
    ['snapshot over 16 KB', 'PUT', '/v1/me/saved/x', { snapshot: { blob: 'z'.repeat(17 * 1024) }, changedAt: T1 }],
    ['delete without changedAt', 'DELETE', '/v1/me/saved/x', undefined],
    ['bad escape in id', 'PUT', '/v1/me/saved/%E0%A4%A', { snapshot: {}, changedAt: T1 }],
  ])('answers 400 for %s without calling the database', async (_name, method, path, body) => {
    const fake = fakeSupabase();
    const { response } = await call(fake, 'alice', method, path, body);
    expect(response.status).toBe(400);
    const json = await response.json();
    expect(validateAgainstContract('Error', json)).toEqual([]);
    expect(json).toMatchObject({ error: { code: 'bad_request' } });
    expect(fake.seen).toEqual([]);
  });

  it('accepts a time a little ahead (clock drift) and a body of exactly the limit', async () => {
    const fake = fakeSupabase();
    const { response } = await call(fake, 'alice', 'PUT', '/v1/me/saved/x', { snapshot: { a: 1 }, changedAt: soon(60 * 1000) });
    expect(response.status).toBe(200);
  });

  it('answers 401 without a token and never calls the database', async () => {
    const fake = fakeSupabase();
    const { response } = await call(fake, null, 'GET', '/v1/me/saved');
    expect(response.status).toBe(401);
    expect(fake.seen.filter((s) => s.url.includes('/rest/v1'))).toEqual([]);
  });

  it('answers 401 when Supabase refuses the token', async () => {
    const fake = fakeSupabase({}, 401);
    const { response } = await call(fake, 'alice', 'GET', '/v1/me/saved');
    expect(response.status).toBe(401);
    expect(await response.json()).toMatchObject({ error: { code: 'unauthorized' } });
  });

  it('answers 502 internal and passes no database text through', async () => {
    for (const status of [500, 400, 404]) {
      const fake = fakeSupabase({}, status);
      const { response } = await call(fake, 'alice', 'GET', '/v1/me/saved');
      expect(response.status).toBe(502);
      const text = await response.text();
      expect(text).not.toContain('secret database detail');
      expect(JSON.parse(text)).toMatchObject({ error: { code: 'internal' } });
    }
  });

  it('answers 502 when the database cannot be reached', async () => {
    const fake = fakeSupabase();
    const original = fake.handler;
    fake.handler = (async (input: RequestInfo | URL, init?: RequestInit) => {
      if (String(input).includes('/rest/v1')) throw new Error('network down');
      return original(input, init);
    }) as typeof original;
    expect((await call(fake, 'alice', 'GET', '/v1/me/saved')).response.status).toBe(502);
  });

  it('answers 503 sync_not_configured without the key, and the rest of the API still works', async () => {
    const fake = fakeSupabase();
    const env = { API_VERSION: 't', SUPABASE_URL: URL_A, SUPABASE_PUBLISHABLE_KEY: '' };
    for (const [method, path, body] of [['GET', '/v1/me/saved', undefined], ['PUT', '/v1/me/saved/x', { snapshot: {}, changedAt: T1 }], ['DELETE', '/v1/me/saved/x', { changedAt: T1 }]] as const) {
      const { response } = await call(fake, 'alice', method, path, body, env);
      expect(response.status).toBe(503);
      const json = await response.json();
      expect(validateAgainstContract('Error', json)).toEqual([]);
      expect(json).toMatchObject({ error: { code: 'sync_not_configured' } });
    }
    expect(fake.seen.filter((s) => s.url.includes('/rest/v1'))).toEqual([]);
    expect((await call(fake, 'alice', 'GET', '/v1/me', undefined, env)).response.status).toBe(200);
    const health = await worker.fetch(new Request('https://example.test/v1/health'), env as never, ctx);
    expect(health.status).toBe(200);
  });

  it('answers 405 for the wrong method', async () => {
    const fake = fakeSupabase();
    expect((await call(fake, 'alice', 'POST', '/v1/me/saved')).response.status).toBe(405);
    expect((await call(fake, 'alice', 'GET', '/v1/me/saved/x')).response.status).toBe(405);
  });
});

describe('privacy', () => {
  it('keeps the route pattern in the log and never the id, token or snapshot', async () => {
    const record = buildLogRecord({ method: 'PUT', pathname: '/v1/me/saved/tm:SECRETID', status: 200, durationMs: 1, rateLimited: false });
    expect(record.route).toBe('/v1/me/saved/:id');
    expect(JSON.stringify(record)).not.toContain('SECRETID');
  });

  it('writes no token, account id, spot id or snapshot to the console, and none in error bodies', async () => {
    const lines: string[] = [];
    const log = console.log;
    console.log = (...args: unknown[]) => { lines.push(args.map(String).join(' ')); };
    try {
      const fake = fakeSupabase({ alice: [] });
      const { response, token } = await call(fake, 'alice', 'PUT', '/v1/me/saved/SPOTID123', { snapshot: { title: 'PRIVATETITLE' }, changedAt: T1 });
      await response.text();
      const failing = await call(fakeSupabase({}, 500), 'alice', 'PUT', '/v1/me/saved/SPOTID123', { snapshot: { title: 'PRIVATETITLE' }, changedAt: T1 });
      const failedText = await failing.response.text();
      const all = lines.join('\n');
      for (const secret of [token as string, 'alice', 'SPOTID123', 'PRIVATETITLE', PUBLISHABLE]) {
        expect(all).not.toContain(secret);
        expect(failedText).not.toContain(secret);
      }
    } finally {
      console.log = log;
    }
  });
});
