import type { ActivityDetail, ActivityQuery, ActivitySummary, Price } from '../types';
import { ProviderError, type ActivityProvider, type ProviderContext } from './adapter';
import { LAUNCH_CURRENCY } from './market';
import { getJson } from './http';
import { ProviderPacer } from './pacer';
import { lastDayOf, londonDay, londonInstant, queryWindow } from './dates';
import { coordinatesFrom, httpUrl, isObject, number, text } from './normalize';

// Skiddle events search (UK events). Docs: https://www.skiddle.com/api/ and the
// archived wiki at https://github.com/Skiddle/web-api/wiki/Events-API. The key
// is the `api_key` query parameter, from the Worker secret SKIDDLE_API_KEY.
// Error messages and logs never include the URL.
//
// Not confirmed against a live response (the docs do not show one): the
// per-event field names. They follow the Skiddle PHP SDK demo, which reads
// `eventname`, `venue.name`, `venue.town`, `date`, `largeimageurl` and `link`;
// `id`, `venue.latitude`/`longitude`, `imageurl`, `starttime` and `entryprice`
// are assumed. Each item is read defensively, so a missing field loses that
// field and nothing else.

export const SKIDDLE_CREDIT = 'Skiddle';

const DEFAULT_BASE_URL = 'https://www.skiddle.com';
const DEFAULT_RADIUS_MI = 5;
const PAGE_SIZE = 50;
const NAMESPACE = 'skiddle:';
// Skiddle does not publish a numeric limit ("may rate-limit excessive
// requests"), so keep a conservative gap and a daily cap of our own.
const MIN_INTERVAL_MS = 200;
const DAILY_LIMIT = 1000;

let sharedPacer: ProviderPacer | null = null;
function defaultPacer(): ProviderPacer {
  sharedPacer ??= new ProviderPacer({ provider: 'skiddle', minIntervalMs: MIN_INTERVAL_MS, dailyLimit: DAILY_LIMIT });
  return sharedPacer;
}

export interface SkiddleOptions {
  apiKey: string;
  fetch?: typeof fetch;
  baseUrl?: string;
  pacer?: ProviderPacer;
}

export class SkiddleProvider implements ActivityProvider {
  readonly id = 'skiddle' as const;
  readonly detailSupported = false;
  private readonly options: SkiddleOptions;

  constructor(options: SkiddleOptions) {
    this.options = options;
  }

  // Sorted by distance. Mood does not narrow Skiddle: its genre filter is not part of this adapter yet.
  async search(query: ActivityQuery, ctx: ProviderContext): Promise<ActivitySummary[]> {
    const window = queryWindow(query, ctx.now);
    const params = new URLSearchParams({
      latitude: String(query.lat),
      longitude: String(query.lng),
      radius: String(Math.max(1, Math.round(query.radiusMi ?? DEFAULT_RADIUS_MI))),
      minDate: londonDay(window.from),
      maxDate: lastDayOf(window),
      order: 'distance',
      limit: String(PAGE_SIZE),
      offset: '0',
    });
    const keyword = query.q?.trim();
    if (keyword) params.set('keyword', keyword);

    const body = await this.get('/api/v1/events/search/', params, ctx);
    if (!isObject(body) || errorField(body.error)) {
      throw new ProviderError('skiddle', 'bad_response', 200);
    }
    if (!Array.isArray(body.results)) {
      throw new ProviderError('skiddle', 'bad_response', 200);
    }
    return body.results.map(eventSummary).filter((item): item is ActivitySummary => item !== null);
  }

  // The detail endpoint is not confirmed against Skiddle's docs yet, so no call
  // is made and the event is not returned by id.
  async detail(_id: string, _ctx: ProviderContext): Promise<ActivityDetail | null> {
    return null;
  }

  private async get(path: string, params: URLSearchParams, ctx: ProviderContext): Promise<unknown> {
    const pacer = this.options.pacer ?? defaultPacer();
    await pacer.acquire(ctx.signal);
    params.set('api_key', this.options.apiKey);
    const base = this.options.baseUrl ?? DEFAULT_BASE_URL;
    const { body } = await getJson(this.options.fetch ?? fetch, `${base}${path}?${params.toString()}`, ctx.signal, 'skiddle');
    return body;
  }
}

// Skiddle reports errors with an error field; 0, empty or absent means none.
function errorField(value: unknown): boolean {
  if (value === undefined || value === null || value === 0 || value === '' || value === false) return false;
  return true;
}

// Entry price: "Free" or a number. Anything else is unknown.
function priceOf(value: unknown): Price {
  const raw = text(value) ?? (typeof value === 'number' ? String(value) : null);
  if (raw === null) return { kind: 'unknown', from: null, to: null, currency: null };
  if (/free/i.test(raw)) return { kind: 'free', from: null, to: null, currency: null };
  const amount = number(raw.replace(/[^0-9.]/g, ''));
  if (amount === null) return { kind: 'unknown', from: null, to: null, currency: null };
  return { kind: 'range', from: amount, to: amount, currency: LAUNCH_CURRENCY };
}

// Date as YYYY-MM-DD with an optional HH:MM[:SS] start time, read as London
// wall-clock time. Without a time the start is unknown.
function startOf(date: unknown, time: unknown): string | null {
  const day = text(date);
  const clock = text(time);
  if (day === null || clock === null) return null;
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(day);
  const hm = /^(\d{1,2}):(\d{2})/.exec(clock);
  if (!match || !hm) return null;
  const instant = londonInstant(Number(match[1]), Number(match[2]), Number(match[3]), Number(hm[1]), Number(hm[2]));
  return Number.isNaN(instant.getTime()) ? null : instant.toISOString();
}

// Normalizes one result. Returns null for an item without an id or a name.
export function eventSummary(raw: unknown): ActivitySummary | null {
  if (!isObject(raw)) return null;
  const id = text(raw.id) ?? (typeof raw.id === 'number' ? String(raw.id) : null);
  const title = text(raw.eventname);
  if (id === null || title === null) return null;

  const venue = isObject(raw.venue) ? raw.venue : {};
  const summary: ActivitySummary = {
    id: `${NAMESPACE}${id}`,
    kind: 'event',
    source: 'skiddle',
    title,
    price: priceOf(raw.entryprice),
    coordinates: coordinatesFrom(venue.latitude, venue.longitude),
    imageUrl: httpUrl(raw.largeimageurl) ?? httpUrl(raw.imageurl),
    imageCredit: SKIDDLE_CREDIT,
    startsAt: startOf(raw.date, raw.starttime),
    endsAt: null,
    venue: text(venue.name),
    category: null,
    address: null,
    openingHours: null,
  };
  const thumbnail = httpUrl(raw.imageurl);
  if (thumbnail !== null) summary.thumbnailUrl = thumbnail;
  const bookingUrl = httpUrl(raw.link);
  if (bookingUrl !== null) summary.bookingUrl = bookingUrl;
  return summary;
}
