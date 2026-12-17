import type { ActivityDetail, ActivityQuery, ActivitySummary, Price } from '../types';
import { ProviderError, type ActivityProvider, type ProviderContext } from './adapter';
import { LAUNCH_COUNTRY_CODE } from './market';
import { ticketmasterSegmentsFor } from './moods';
import { geohash } from './geohash';
import { getJson } from './http';
import { ProviderPacer } from './pacer';
import { queryWindow, utcSeconds } from './dates';
import { coordinatesFrom, httpUrl, isObject, number, text } from './normalize';

// Ticketmaster Discovery API v2, events search. Docs:
// https://developer.ticketmaster.com/products-and-docs/apis/discovery-api/v2/
// The key is the `apikey` query parameter, set per call from the Worker secret
// TICKETMASTER_API_KEY. It sits in the URL, so error messages and logs never
// include the URL.

export const TICKETMASTER_CREDIT = 'Ticketmaster';

const DEFAULT_BASE_URL = 'https://app.ticketmaster.com';
const DEFAULT_RADIUS_MI = 5;
const PAGE_SIZE = 50;
const NAMESPACE = 'tm:';
// Published limits: 5 requests a second and 5,000 calls a day.
const MIN_INTERVAL_MS = 200;
const DAILY_LIMIT = 5000;
// geoPoint precision 9 is about 5 m, far finer than the radius.
const GEOHASH_PRECISION = 9;

let sharedPacer: ProviderPacer | null = null;
function defaultPacer(): ProviderPacer {
  sharedPacer ??= new ProviderPacer({ provider: 'ticketmaster', minIntervalMs: MIN_INTERVAL_MS, dailyLimit: DAILY_LIMIT });
  return sharedPacer;
}

export interface TicketmasterOptions {
  apiKey: string;
  fetch?: typeof fetch;
  baseUrl?: string;
  pacer?: ProviderPacer;
  countryCode?: string;
}

export class TicketmasterProvider implements ActivityProvider {
  readonly id = 'ticketmaster' as const;
  private readonly options: TicketmasterOptions;

  constructor(options: TicketmasterOptions) {
    this.options = options;
  }

  async search(query: ActivityQuery, ctx: ProviderContext): Promise<ActivitySummary[]> {
    const window = queryWindow(query, ctx.now);
    const params = new URLSearchParams({
      geoPoint: geohash(query.lat, query.lng, GEOHASH_PRECISION),
      radius: String(Math.max(1, Math.round(query.radiusMi ?? DEFAULT_RADIUS_MI))),
      unit: 'miles',
      startDateTime: utcSeconds(window.from),
      endDateTime: utcSeconds(window.to),
      countryCode: this.options.countryCode ?? LAUNCH_COUNTRY_CODE,
      sort: 'distance,asc',
      size: String(PAGE_SIZE),
      page: '0',
    });
    const segments = ticketmasterSegmentsFor(query.moods);
    if (segments.length > 0) params.set('classificationName', segments.join(','));
    const keyword = query.q?.trim();
    if (keyword) params.set('keyword', keyword);

    const body = await this.get('/discovery/v2/events.json', params, ctx);
    if (!isObject(body) || (!('_embedded' in body) && !('page' in body))) {
      throw new ProviderError('ticketmaster', 'bad_response', 200);
    }
    const embedded = isObject(body._embedded) ? body._embedded : {};
    const events = Array.isArray(embedded.events) ? embedded.events : [];
    return events.map(eventSummary).filter((item): item is ActivitySummary => item !== null);
  }

  async detail(id: string, ctx: ProviderContext): Promise<ActivityDetail | null> {
    if (!id.startsWith(NAMESPACE)) return null;
    const providerId = id.slice(NAMESPACE.length);
    const body = await this.get(`/discovery/v2/events/${encodeURIComponent(providerId)}.json`, new URLSearchParams(), ctx);
    const summary = eventSummary(body);
    if (!summary) return null;
    return {
      ...summary,
      description: null,
      durationMinutes: null,
      groupSize: null,
      skillLevel: null,
      inclusions: [],
      rating: null,
      reviewCount: null,
      hostName: null,
      timeSlots: [],
      photos: [],
    };
  }

  private async get(path: string, params: URLSearchParams, ctx: ProviderContext): Promise<unknown> {
    const pacer = this.options.pacer ?? defaultPacer();
    await pacer.acquire(ctx.signal);
    params.set('apikey', this.options.apiKey);
    const base = this.options.baseUrl ?? DEFAULT_BASE_URL;
    const { body } = await getJson(this.options.fetch ?? fetch, `${base}${path}?${params.toString()}`, ctx.signal, 'ticketmaster');
    return body;
  }
}

function priceOf(value: unknown): Price {
  const range = Array.isArray(value) && isObject(value[0]) ? value[0] : null;
  const min = number(range?.min);
  const max = number(range?.max);
  const currency = text(range?.currency);
  if (min === null || max === null || currency === null) {
    return { kind: 'unknown', from: null, to: null, currency: null };
  }
  if (min === 0 && max === 0) return { kind: 'free', from: null, to: null, currency: null };
  return { kind: 'range', from: min, to: max, currency };
}

// The widest image, so the card is not drawn from a thumbnail.
function imageOf(value: unknown): string | null {
  if (!Array.isArray(value)) return null;
  let best: { url: string; width: number } | null = null;
  for (const image of value) {
    if (!isObject(image)) continue;
    const url = httpUrl(image.url);
    if (url === null) continue;
    const width = number(image.width) ?? 0;
    if (best === null || width > best.width) best = { url, width };
  }
  return best?.url ?? null;
}

// Smallest photo that is at least this wide, else the smallest one there is.
const THUMBNAIL_MIN_WIDTH = 200;

interface SizedImage {
  url: string;
  width: number;
  height: number;
}

function sizedImages(value: unknown): SizedImage[] {
  if (!Array.isArray(value)) return [];
  const out: SizedImage[] = [];
  for (const image of value) {
    if (!isObject(image)) continue;
    const url = httpUrl(image.url);
    const width = number(image.width);
    const height = number(image.height);
    if (url !== null && width !== null && height !== null && width > 0 && height > 0) out.push({ url, width, height });
  }
  return out;
}

// The widest photo with stated sizes, for the large Discover photo.
function featuredOf(value: unknown): SizedImage | null {
  return sizedImages(value).reduce<SizedImage | null>((best, image) => (best === null || image.width > best.width ? image : best), null);
}

function thumbnailOf(value: unknown): string | null {
  const sorted = sizedImages(value).sort((a, b) => a.width - b.width);
  return (sorted.find((image) => image.width >= THUMBNAIL_MIN_WIDTH) ?? sorted[0])?.url ?? null;
}

// Normalizes one event. Returns null for an item without an id or a name, so
// a malformed item is skipped instead of failing the whole response.
export function eventSummary(raw: unknown): ActivitySummary | null {
  if (!isObject(raw)) return null;
  const id = text(raw.id);
  const title = text(raw.name);
  if (id === null || title === null) return null;

  const dates = isObject(raw.dates) ? raw.dates : {};
  const start = isObject(dates.start) ? dates.start : {};
  const end = isObject(dates.end) ? dates.end : {};
  const venues = isObject(raw._embedded) && Array.isArray(raw._embedded.venues) ? raw._embedded.venues : [];
  const venue = isObject(venues[0]) ? venues[0] : {};
  const location = isObject(venue.location) ? venue.location : {};

  const summary: ActivitySummary = {
    id: `${NAMESPACE}${id}`,
    kind: 'event',
    source: 'ticketmaster',
    title,
    price: priceOf(raw.priceRanges),
    coordinates: coordinatesFrom(location.latitude, location.longitude),
    imageUrl: imageOf(raw.images),
    imageCredit: TICKETMASTER_CREDIT,
    startsAt: instantOf(start.dateTime),
    endsAt: instantOf(end.dateTime),
    venue: text(venue.name),
    category: null,
    address: null,
    openingHours: null,
  };
  const bookingUrl = httpUrl(raw.url);
  if (bookingUrl !== null) summary.bookingUrl = bookingUrl;
  const thumbnail = thumbnailOf(raw.images);
  if (thumbnail !== null) summary.thumbnailUrl = thumbnail;
  const featured = featuredOf(raw.images);
  if (featured !== null) summary.featuredImage = featured;
  return summary;
}

function instantOf(value: unknown): string | null {
  const raw = text(value);
  if (raw === null || Number.isNaN(Date.parse(raw))) return null;
  return new Date(raw).toISOString();
}
