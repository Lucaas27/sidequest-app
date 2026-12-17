import type { ActivityDetail, ActivityQuery, ActivitySummary, Coordinates, Price, TimeSlot } from '../types';
import { ProviderError, type ActivityProvider, type ProviderContext } from './adapter';
import { LAUNCH_CURRENCY } from './market';
import { viatorTagsFor } from './moods';
import { requestJson } from './http';
import { distanceMetres, coordinatesFrom, httpUrl, isObject, number, text } from './normalize';
import { lastDayOf, londonDay, londonInstant, queryWindow } from './dates';

// Viator Partner API v2: https://docs.viator.com/partner-api/technical/
// Credentials are sent only in the exp-api-key header and are never logged.

const DEFAULT_BASE_URL = 'https://api.viator.com/partner';
export const VIATOR_CREDIT = 'Viator';
const NAMESPACE = 'viator:';
export const DESTINATIONS_KEY = 'viator:destinations';
// The search endpoint's page size cap in the partner guide.
const PAGE_SIZE = 50;
// Viator's images come in several sizes. The card wants a mid-size one: the
// smallest variant at least this wide, otherwise the widest.
const MID_IMAGE_MIN_WIDTH = 480;
const PROVIDER = 'viator' as const;

export interface Destination {
  id: string;
  name: string;
  center: Coordinates | null;
}

// Where the destination taxonomy is kept (Workers KV in production). A minimal
// interface, so the tests can use an in-memory store.
export interface DestinationStore {
  get(key: string): Promise<string | null>;
  put(key: string, value: string): Promise<void>;
}

export interface ViatorOptions {
  apiKey: string;
  fetch?: typeof fetch;
  baseUrl?: string;
  store: DestinationStore;
}

export class ViatorProvider implements ActivityProvider {
  readonly id = PROVIDER;
  private readonly options: ViatorOptions;

  constructor(options: ViatorOptions) {
    this.options = options;
  }

  async search(query: ActivityQuery, ctx: ProviderContext): Promise<ActivitySummary[]> {
    const destination = nearestDestination({ lat: query.lat, lng: query.lng }, await loadDestinations(this.options.store));
    // No destination for this point (or the taxonomy was never fetched): nothing to search.
    if (destination === null) return [];

    const window = queryWindow(query, ctx.now);
    const filtering: Record<string, unknown> = {
      destination: destination.id,
      startDate: londonDay(window.from),
      endDate: lastDayOf(window),
    };
    const tags = viatorTagsFor(query.moods);
    if (tags.length > 0) filtering.tags = tags;
    if (query.maxPrice !== undefined) filtering.highestPrice = query.maxPrice;

    const body = await this.post('/products/search', {
      filtering,
      pagination: { start: 1, count: PAGE_SIZE },
      currency: LAUNCH_CURRENCY,
    }, ctx);
    if (!isObject(body) || !Array.isArray(body.products)) {
      throw new ProviderError(PROVIDER, 'bad_response', 200);
    }
    const products = body.products.filter(isObject);
    const refs = products.map(locationRefOf).filter((ref): ref is string => ref !== null);
    const locations = await this.locate(refs, ctx);

    const search = query.q?.trim().toLowerCase();
    return products
      .map((raw) => summaryOf(raw, coordinatesOf(raw, locations)))
      .filter((item): item is ActivitySummary => item !== null)
      .filter((item) => !search || item.title.toLowerCase().includes(search));
  }

  async detail(id: string, ctx: ProviderContext): Promise<ActivityDetail | null> {
    if (!id.startsWith(NAMESPACE)) return null;
    const code = id.slice(NAMESPACE.length);

    let product: unknown;
    try {
      product = await this.get(`/products/${encodeURIComponent(code)}`, ctx);
    } catch (error) {
      // An unknown product is a missing activity, not a failed provider.
      if (error instanceof ProviderError && error.status === 404) return null;
      throw error;
    }
    if (!isObject(product)) return null;

    const locations = await this.locate(stringList(locationRefOf(product)), ctx);
    const summary = summaryOf(product, coordinatesOf(product, locations));
    if (!summary) return null;

    const schedule = await this.get(`/availability/schedules/${encodeURIComponent(code)}`, ctx);
    return {
      ...summary,
      description: text(product.description),
      durationMinutes: null,
      groupSize: null,
      skillLevel: null,
      inclusions: [],
      rating: ratingOf(product),
      reviewCount: reviewCountOf(product),
      hostName: null,
      timeSlots: timeSlotsOf(schedule, ctx.now),
      photos: photosOf(product.images),
    };
  }

  // The destinations the daily refresh keeps in the store.
  async refreshDestinations(ctx: ProviderContext): Promise<number> {
    const body = await this.get('/destinations', ctx);
    if (!isObject(body) || !Array.isArray(body.destinations)) throw new ProviderError(PROVIDER, 'bad_response', 200);
    const destinations = destinationsOf(body);
    await this.options.store.put(DESTINATIONS_KEY, JSON.stringify(destinations));
    return destinations.length;
  }

  // Coordinates for the given location references, keyed by ref.
  private async locate(refs: readonly string[], ctx: ProviderContext): Promise<Map<string, Coordinates>> {
    const found = new Map<string, Coordinates>();
    if (refs.length === 0) return found;
    const body = await this.post('/locations/bulk', { locations: [...new Set(refs)] }, ctx);
    const list = isObject(body) && Array.isArray(body.locations) ? body.locations : [];
    for (const raw of list) {
      if (!isObject(raw)) continue;
      const ref = text(raw.reference);
      const center = isObject(raw.center) ? raw.center : {};
      const point = coordinatesFrom(center.latitude, center.longitude);
      if (ref !== null && point !== null) found.set(ref, point);
    }
    return found;
  }

  private async get(path: string, ctx: ProviderContext): Promise<unknown> {
    return this.call(path, { method: 'GET' }, ctx);
  }

  private async post(path: string, body: unknown, ctx: ProviderContext): Promise<unknown> {
    return this.call(path, { method: 'POST', body }, ctx);
  }

  private async call(path: string, options: { method: 'GET' | 'POST'; body?: unknown }, ctx: ProviderContext): Promise<unknown> {
    const base = this.options.baseUrl ?? DEFAULT_BASE_URL;
    const { body } = await requestJson(this.options.fetch ?? fetch, `${base}${path}`, ctx.signal, PROVIDER, {
      method: options.method,
      body: options.body,
      headers: {
        'exp-api-key': this.options.apiKey,
        accept: 'application/json;version=2.0',
        'accept-language': 'en-US',
      },
    });
    return body;
  }
}

// Select the geographically nearest destination center.
export function nearestDestination(point: Coordinates, destinations: readonly Destination[]): Destination | null {
  let nearest: Destination | null = null;
  let nearestMetres = Infinity;
  for (const destination of destinations) {
    if (destination.center === null) continue;
    const metres = distanceMetres(point, destination.center);
    if (metres < nearestMetres) {
      nearest = destination;
      nearestMetres = metres;
    }
  }
  return nearest;
}

export async function loadDestinations(store: DestinationStore): Promise<Destination[]> {
  const stored = await store.get(DESTINATIONS_KEY);
  if (stored === null) return [];
  try {
    const parsed: unknown = JSON.parse(stored);
    return Array.isArray(parsed) ? parsed.filter(isDestination) : [];
  } catch {
    return [];
  }
}

function isDestination(value: unknown): value is Destination {
  return isObject(value) && typeof value.id === 'string' && typeof value.name === 'string';
}

function destinationsOf(body: unknown): Destination[] {
  const list = isObject(body) && Array.isArray(body.destinations) ? body.destinations : [];
  const out: Destination[] = [];
  for (const raw of list) {
    if (!isObject(raw)) continue;
    const id = identifier(raw.destinationId);
    const name = text(raw.name);
    if (id === null || name === null) continue;
    const center = isObject(raw.center) ? raw.center : {};
    out.push({ id, name, center: coordinatesFrom(center.latitude, center.longitude) });
  }
  return out;
}

function identifier(value: unknown): string | null {
  if (typeof value === 'number' && Number.isInteger(value)) return String(value);
  return text(value);
}

function stringList(value: string | null): string[] {
  return value === null ? [] : [value];
}

// The location reference of a product (logistics.start[].location.ref). Unconfirmed in the public docs.
function locationRefOf(raw: Record<string, unknown>): string | null {
  const logistics = isObject(raw.logistics) ? raw.logistics : {};
  const starts = Array.isArray(logistics.start) ? logistics.start : [];
  const first = isObject(starts[0]) ? starts[0] : {};
  const location = isObject(first.location) ? first.location : {};
  return text(location.ref);
}

function coordinatesOf(raw: Record<string, unknown>, locations: Map<string, Coordinates>): Coordinates | null {
  const ref = locationRefOf(raw);
  return ref === null ? null : (locations.get(ref) ?? null);
}

function priceOf(raw: Record<string, unknown>): Price {
  const pricing = isObject(raw.pricing) ? raw.pricing : {};
  const summary = isObject(pricing.summary) ? pricing.summary : {};
  const from = number(summary.fromPrice);
  const currency = text(pricing.currency);
  if (from === null || currency === null) return { kind: 'unknown', from: null, to: null, currency: null };
  // The docs give a from-price only, so there is no upper bound.
  if (from === 0) return { kind: 'free', from: null, to: null, currency: null };
  return { kind: 'range', from, to: null, currency };
}

function ratingOf(raw: Record<string, unknown>): number | null {
  const reviews = isObject(raw.reviews) ? raw.reviews : {};
  return number(reviews.combinedAverageRating);
}

function reviewCountOf(raw: Record<string, unknown>): number | null {
  const reviews = isObject(raw.reviews) ? raw.reviews : {};
  const total = number(reviews.totalReviews);
  return total === null ? null : Math.max(0, Math.floor(total));
}

interface Variant {
  url: string;
  width: number;
  height: number;
}

// Photo widths for the one large Discover photo and for list thumbnails.
const FEATURED_IMAGE_MIN_WIDTH = 720;
const THUMBNAIL_MIN_WIDTH = 200;

function variantsOf(image: Record<string, unknown>): Variant[] {
  if (!Array.isArray(image.variants)) return [];
  const out: Variant[] = [];
  for (const variant of image.variants) {
    if (!isObject(variant)) continue;
    const url = httpUrl(variant.url);
    if (url !== null) out.push({ url, width: number(variant.width) ?? 0, height: number(variant.height) ?? 0 });
  }
  return out;
}

function midVariant(variants: Variant[]): string | null {
  const sorted = [...variants].sort((a, b) => a.width - b.width);
  const mid = sorted.find((variant) => variant.width >= MID_IMAGE_MIN_WIDTH) ?? sorted[sorted.length - 1];
  return mid?.url ?? null;
}

function smallestFrom(variants: Variant[], minWidth: number): Variant | null {
  const sorted = [...variants].sort((a, b) => a.width - b.width);
  return sorted.find((variant) => variant.width >= minWidth) ?? null;
}

// The cover image (isCover), else the first one with a usable variant. Its
// credit is the image's own source, or Viator.
// The variants of the same image coverOf picks.
function coverVariants(value: unknown): Variant[] | null {
  if (!Array.isArray(value)) return null;
  const images = value.filter(isObject);
  const ordered = [...images.filter((image) => image.isCover === true), ...images.filter((image) => image.isCover !== true)];
  for (const image of ordered) {
    const variants = variantsOf(image);
    if (midVariant(variants) !== null) return variants;
  }
  return null;
}

function coverOf(value: unknown): { url: string; credit: string } | null {
  if (!Array.isArray(value)) return null;
  const images = value.filter(isObject);
  const ordered = [...images.filter((image) => image.isCover === true), ...images.filter((image) => image.isCover !== true)];
  for (const image of ordered) {
    const url = midVariant(variantsOf(image));
    if (url !== null) return { url, credit: text(image.imageSource) ?? VIATOR_CREDIT };
  }
  return null;
}

function photosOf(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  const urls: string[] = [];
  for (const image of value.filter(isObject)) {
    const url = midVariant(variantsOf(image));
    if (url !== null) urls.push(url);
  }
  return urls;
}

// Normalizes one product. Returns null for an item without a code or a title,
// so a malformed product is skipped rather than failing the whole response.
// The booking URL is productUrl as Viator gives it, tracking parameters and all.
export function summaryOf(raw: Record<string, unknown>, coordinates: Coordinates | null): ActivitySummary | null {
  const code = text(raw.productCode);
  const title = text(raw.title);
  if (code === null || title === null) return null;

  const cover = coverOf(raw.images);
  const summary: ActivitySummary = {
    id: `${NAMESPACE}${code}`,
    kind: 'experience',
    source: PROVIDER,
    title,
    rating: ratingOf(raw),
    price: priceOf(raw),
    coordinates,
    imageUrl: cover?.url ?? null,
    imageCredit: cover?.credit ?? null,
    startsAt: null,
    endsAt: null,
    venue: null,
    category: null,
    address: null,
    openingHours: null,
  };
  const cover0 = coverVariants(raw.images);
  const thumbnail = cover0 === null ? null : (smallestFrom(cover0, THUMBNAIL_MIN_WIDTH) ?? [...cover0].sort((a, b) => a.width - b.width)[0]);
  if (thumbnail) summary.thumbnailUrl = thumbnail.url;
  const featured = cover0 === null ? null : smallestFrom(cover0, FEATURED_IMAGE_MIN_WIDTH);
  if (featured && featured.height > 0) summary.featuredImage = { url: featured.url, width: featured.width, height: featured.height };
  const bookingUrl = httpUrl(raw.productUrl);
  if (bookingUrl !== null) summary.bookingUrl = bookingUrl;
  return summary;
}

// Schedules describe recurring local times. Expand the next 30 days in the
// launch market's time zone, respecting seasons and unavailable dates.
export function timeSlotsOf(body: unknown, now = new Date()): TimeSlot[] {
  const items = isObject(body) && Array.isArray(body.bookableItems) ? body.bookableItems : [];
  const slots = new Set<string>();
  const today = londonDay(now);
  const first = Date.parse(`${today}T00:00:00Z`);
  const weekdays = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];
  for (const item of items) {
    if (!isObject(item) || !Array.isArray(item.seasons)) continue;
    for (const season of item.seasons) {
      if (!isObject(season) || !Array.isArray(season.pricingRecords)) continue;
      for (const record of season.pricingRecords) {
        if (!isObject(record) || !Array.isArray(record.daysOfWeek) || !Array.isArray(record.timedEntries)) continue;
        for (let offset = 0; offset < 30; offset++) {
          const day = new Date(first + offset * 86400000);
          const date = day.toISOString().slice(0, 10);
          if (date < String(season.startDate) || (typeof season.endDate === 'string' && date > season.endDate) || !record.daysOfWeek.includes(weekdays[day.getUTCDay()])) continue;
          for (const entry of record.timedEntries) {
            if (!isObject(entry) || typeof entry.startTime !== 'string' || !/^([01]\d|2[0-3]):[0-5]\d$/.test(entry.startTime)) continue;
            if (Array.isArray(entry.unavailableDates) && entry.unavailableDates.some((v: unknown) => isObject(v) && v.date === date)) continue;
            const [hour, minute] = entry.startTime.split(':').map(Number);
            const instant = londonInstant(day.getUTCFullYear(), day.getUTCMonth() + 1, day.getUTCDate(), hour, minute);
            if (instant >= now) slots.add(instant.toISOString());
          }
        }
      }
    }
  }
  return [...slots].sort().map((startsAt) => ({ startsAt, available: null, priceFrom: null }));
}
