// Saved spots through Supabase PostgREST, using the caller's own sign-in token.
// The token goes through unchanged and row level security decides which rows the
// caller can see. No service-role key exists here. Nothing from Supabase's body is
// passed on in an error, and ids, tokens and snapshots are never logged.

export interface SyncEnv {
  SUPABASE_URL?: string;
  SUPABASE_PUBLISHABLE_KEY?: string;
}

export interface SavedItem {
  id: string;
  snapshot: Record<string, unknown> | null;
  removed: boolean;
  changedAt: string;
}

export type SyncResult<T> = { ok: true; value: T } | { ok: false; reason: 'not_configured' | 'unauthorized' | 'failed' };

export type SyncFetch = (input: string, init: RequestInit) => Promise<Response>;

export const MAX_ID_LENGTH = 200;
export const MAX_SNAPSHOT_BYTES = 16 * 1024;
const MAX_FUTURE_MS = 5 * 60 * 1000;
const TIMEOUT_MS = 5000;
const MAX_ROWS = 5000;

export function syncConfigured(env: SyncEnv): boolean {
  return Boolean(env.SUPABASE_URL?.trim() && env.SUPABASE_PUBLISHABLE_KEY?.trim());
}

/** Returns a normalised ISO time, or null when the text is not a time or is more than 5 minutes ahead. */
export function parseChangedAt(value: unknown, now = Date.now()): string | null {
  if (typeof value !== 'string' || value.length > 40 || !/^\d{4}-\d{2}-\d{2}T/.test(value)) return null;
  const time = Date.parse(value);
  if (!Number.isFinite(time) || time > now + MAX_FUTURE_MS) return null;
  return new Date(time).toISOString();
}

export function validId(id: string): boolean {
  return id.length >= 1 && id.length <= MAX_ID_LENGTH;
}

export function validSnapshot(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return false;
  return new TextEncoder().encode(JSON.stringify(value)).length <= MAX_SNAPSHOT_BYTES;
}

interface Row {
  activity_id?: unknown;
  snapshot?: unknown;
  removed?: unknown;
  changed_at?: unknown;
}

function toItem(row: unknown): SavedItem | null {
  if (row === null || typeof row !== 'object') return null;
  const { activity_id, snapshot, removed, changed_at } = row as Row;
  if (typeof activity_id !== 'string' || typeof removed !== 'boolean' || typeof changed_at !== 'string') return null;
  const time = Date.parse(changed_at);
  if (!Number.isFinite(time)) return null;
  const snap = snapshot !== null && typeof snapshot === 'object' && !Array.isArray(snapshot) ? (snapshot as Record<string, unknown>) : null;
  return { id: activity_id, snapshot: snap, removed, changedAt: new Date(time).toISOString() };
}

async function call(
  env: SyncEnv,
  authorization: string,
  path: string,
  init: { method: string; body?: unknown },
  fetcher: SyncFetch,
): Promise<SyncResult<unknown>> {
  const base = env.SUPABASE_URL?.trim().replace(/\/+$/, '');
  const key = env.SUPABASE_PUBLISHABLE_KEY?.trim();
  if (!base || !key) return { ok: false, reason: 'not_configured' };
  try {
    const response = await fetcher(`${base}/rest/v1/${path}`, {
      method: init.method,
      headers: {
        apikey: key,
        Authorization: authorization,
        Accept: 'application/json',
        ...(init.body === undefined ? {} : { 'Content-Type': 'application/json' }),
      },
      ...(init.body === undefined ? {} : { body: JSON.stringify(init.body) }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (response.status === 401) return { ok: false, reason: 'unauthorized' };
    if (!response.ok) return { ok: false, reason: 'failed' };
    // A function that returns nothing answers with an empty body.
    const text = await response.text();
    return { ok: true, value: text.trim() === '' ? null : JSON.parse(text) };
  } catch {
    return { ok: false, reason: 'failed' };
  }
}

export async function listSaved(env: SyncEnv, authorization: string, fetcher: SyncFetch = fetch): Promise<SyncResult<SavedItem[]>> {
  const result = await call(env, authorization, `saved_spots?select=activity_id,snapshot,removed,changed_at&order=changed_at.desc&limit=${MAX_ROWS}`, { method: 'GET' }, fetcher);
  if (!result.ok) return result;
  if (!Array.isArray(result.value)) return { ok: false, reason: 'failed' };
  const items = result.value.map(toItem);
  if (items.some((item) => item === null)) return { ok: false, reason: 'failed' };
  return { ok: true, value: items as SavedItem[] };
}

/** Saves (snapshot given) or removes (snapshot null) one spot. Returns the stored row, which is newer when this change was older. */
export async function applySavedChange(
  env: SyncEnv,
  authorization: string,
  change: { id: string; snapshot: Record<string, unknown> | null; changedAt: string },
  fetcher: SyncFetch = fetch,
): Promise<SyncResult<SavedItem>> {
  const result = await call(
    env,
    authorization,
    'rpc/apply_saved_change',
    {
      method: 'POST',
      body: { p_activity_id: change.id, p_snapshot: change.snapshot, p_removed: change.snapshot === null, p_changed_at: change.changedAt },
    },
    fetcher,
  );
  if (!result.ok) return result;
  const item = toItem(result.value);
  return item ? { ok: true, value: item } : { ok: false, reason: 'failed' };
}

export interface Preferences {
  locationServices: boolean;
  moods: string[];
  maxPrice: number | null;
  maxDistance: number | null;
  currency: string;
  distanceUnit: string;
}

export interface StoredPreferences {
  preferences: Preferences;
  changedAt: string;
}

export const MAX_MOODS = 20;
const MAX_MOOD_LENGTH = 100;
const MAX_UNIT_LENGTH = 10;
const PREFERENCE_KEYS = ['locationServices', 'moods', 'maxPrice', 'maxDistance', 'currency', 'distanceUnit'];

const limit = (value: unknown): value is number | null => value === null || (typeof value === 'number' && Number.isFinite(value) && value >= 0);
const unit = (value: unknown): value is string => typeof value === 'string' && value.length >= 1 && value.length <= MAX_UNIT_LENGTH;

/** True only for the exact preferences shape. Unknown fields are refused. */
export function validPreferences(value: unknown): value is Preferences {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return false;
  const p = value as Record<string, unknown>;
  if (Object.keys(p).some((key) => !PREFERENCE_KEYS.includes(key))) return false;
  return (
    typeof p.locationServices === 'boolean' &&
    Array.isArray(p.moods) &&
    p.moods.length <= MAX_MOODS &&
    p.moods.every((mood) => typeof mood === 'string' && mood.length <= MAX_MOOD_LENGTH) &&
    limit(p.maxPrice) &&
    limit(p.maxDistance) &&
    unit(p.currency) &&
    unit(p.distanceUnit)
  );
}

function toStored(row: unknown): StoredPreferences | null {
  if (row === null || typeof row !== 'object') return null;
  const { data, changed_at } = row as { data?: unknown; changed_at?: unknown };
  if (typeof changed_at !== 'string' || !validPreferences(data)) return null;
  const time = Date.parse(changed_at);
  if (!Number.isFinite(time)) return null;
  return { preferences: data, changedAt: new Date(time).toISOString() };
}

/** The caller's stored preferences, or null when none were saved yet. */
export async function getPreferences(env: SyncEnv, authorization: string, fetcher: SyncFetch = fetch): Promise<SyncResult<StoredPreferences | null>> {
  const result = await call(env, authorization, 'user_preferences?select=data,changed_at&limit=1', { method: 'GET' }, fetcher);
  if (!result.ok) return result;
  if (!Array.isArray(result.value)) return { ok: false, reason: 'failed' };
  if (result.value.length === 0) return { ok: true, value: null };
  const stored = toStored(result.value[0]);
  return stored ? { ok: true, value: stored } : { ok: false, reason: 'failed' };
}

/** Replaces the preferences. Returns the stored row, which is newer when this change was older. */
export async function applyPreferences(
  env: SyncEnv,
  authorization: string,
  change: { preferences: Preferences; changedAt: string },
  fetcher: SyncFetch = fetch,
): Promise<SyncResult<StoredPreferences>> {
  const result = await call(
    env,
    authorization,
    'rpc/apply_preferences',
    { method: 'POST', body: { p_data: change.preferences, p_changed_at: change.changedAt } },
    fetcher,
  );
  if (!result.ok) return result;
  const stored = toStored(result.value);
  return stored ? { ok: true, value: stored } : { ok: false, reason: 'failed' };
}

/** Deletes the caller's own rows and sign-in identity through the database function. An empty or null answer is success. */
export async function deleteAccount(env: SyncEnv, authorization: string, fetcher: SyncFetch = fetch): Promise<SyncResult<null>> {
  const result = await call(env, authorization, 'rpc/delete_my_account', { method: 'POST', body: {} }, fetcher);
  return result.ok ? { ok: true, value: null } : result;
}
