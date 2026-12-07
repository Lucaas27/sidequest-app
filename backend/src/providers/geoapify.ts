import type { ActivityDetail, ActivityQuery, ActivitySummary, Coordinates } from '../types';
import { ProviderError, type ActivityProvider, type ProviderContext, type ProviderFailure } from './adapter';
import { placeCategoriesFor } from './moods';

// Geoapify Places (OpenStreetMap data) and reverse geocoding. Docs:
// https://apidocs.geoapify.com/docs/places/ and
// https://apidocs.geoapify.com/docs/geocoding/reverse-geocoding/
// The key is passed per call by the Worker (secret GEOAPIFY_API_KEY). It is
// added to the query string only at the last moment, and error messages never
// include the URL.

// Shown in the app wherever place results appear (ODbL requires the credit).
export const OSM_ATTRIBUTION = '© OpenStreetMap contributors';

const DEFAULT_BASE_URL = 'https://api.geoapify.com';
const DEFAULT_RADIUS_MI = 5;
const METRES_PER_MILE = 1609.344;
const DEFAULT_LIMIT = 20;
const MAX_LIMIT = 100;
const PLACE_PREFIX = 'place:geoapify:';

export interface GeoapifyOptions {
  apiKey: string;
  fetch?: typeof fetch;
  baseUrl?: string;
}

export interface PlacePage {
  items: ActivitySummary[];
  attribution: string[];
}

export interface Neighbourhood {
  neighbourhood: string | null;
  city: string | null;
}

export interface Page {
  limit?: number;
  offset?: number;
}

interface GeoJsonFeature {
  properties?: Record<string, unknown>;
  geometry?: { coordinates?: unknown };
}

export class GeoapifyProvider implements ActivityProvider {
  readonly id = 'geoapify' as const;
  private readonly options: GeoapifyOptions;

  constructor(options: GeoapifyOptions) {
    this.options = options;
  }

  async search(query: ActivityQuery, ctx: ProviderContext): Promise<ActivitySummary[]> {
    return (await this.searchPlaces(query, ctx)).items;
  }

  // Places inside the query's circle, narrowed by the moods' categories, one page at a time.
  async searchPlaces(query: ActivityQuery, ctx: ProviderContext, page: Page = {}): Promise<PlacePage> {
    const radiusMetres = Math.round((query.radiusMi ?? DEFAULT_RADIUS_MI) * METRES_PER_MILE);
    const params = new URLSearchParams({
      categories: placeCategoriesFor(query.moods).join(','),
      filter: `circle:${query.lng},${query.lat},${radiusMetres}`,
      bias: `proximity:${query.lng},${query.lat}`,
      limit: String(clampLimit(page.limit)),
      offset: String(Math.max(0, Math.floor(page.offset ?? 0))),
      lang: 'en',
    });
    const features = await this.getFeatures('/v2/places', params, ctx);

    const search = query.q?.trim().toLowerCase();
    const items = features
      .map(placeSummary)
      .filter((item): item is ActivitySummary => item !== null)
      .filter((item) => !search || item.title.toLowerCase().includes(search));
    return { items, attribution: [OSM_ATTRIBUTION] };
  }

  // The neighbourhood and city for any coordinate.
  async reverseNeighbourhood(point: Coordinates, ctx: ProviderContext): Promise<Neighbourhood> {
    const params = new URLSearchParams({ lat: String(point.lat), lon: String(point.lng), lang: 'en' });
    const [feature] = await this.getFeatures('/v1/geocode/reverse', params, ctx);
    const props = feature?.properties ?? {};
    return {
      neighbourhood: text(props.neighbourhood) ?? text(props.suburb),
      city: text(props.city) ?? text(props.town) ?? text(props.village),
    };
  }

  async detail(id: string, ctx: ProviderContext): Promise<ActivityDetail | null> {
    if (!id.startsWith(PLACE_PREFIX)) return null;
    const params = new URLSearchParams({ id: id.slice(PLACE_PREFIX.length), lang: 'en' });
    const [feature] = await this.getFeatures('/v2/place-details', params, ctx);
    const summary = feature ? placeSummary(feature) : null;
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

  private async getFeatures(path: string, params: URLSearchParams, ctx: ProviderContext): Promise<GeoJsonFeature[]> {
    const fetcher = this.options.fetch ?? fetch;
    const base = this.options.baseUrl ?? DEFAULT_BASE_URL;
    params.set('apiKey', this.options.apiKey);
    const url = `${base}${path}?${params.toString()}`;

    let response: Response;
    try {
      response = await fetcher(url, { signal: ctx.signal, headers: { accept: 'application/json' } });
    } catch {
      throw new ProviderError('geoapify', 'unavailable', null);
    }
    if (!response.ok) {
      throw new ProviderError('geoapify', failureFor(response.status), response.status);
    }

    let body: unknown;
    try {
      body = await response.json();
    } catch {
      throw new ProviderError('geoapify', 'bad_response', response.status);
    }
    if (!isFeatureCollection(body)) {
      throw new ProviderError('geoapify', 'bad_response', response.status);
    }
    return body.features;
  }
}

function failureFor(status: number): ProviderFailure {
  if (status === 429) return 'rate_limited';
  if (status === 401 || status === 403) return 'rejected';
  return 'unavailable';
}

function clampLimit(limit: number | undefined): number {
  if (limit === undefined) return DEFAULT_LIMIT;
  return Math.min(MAX_LIMIT, Math.max(1, Math.floor(limit)));
}

function isFeatureCollection(value: unknown): value is { features: GeoJsonFeature[] } {
  return typeof value === 'object' && value !== null && Array.isArray((value as { features?: unknown }).features);
}

function text(value: unknown): string | null {
  return typeof value === 'string' && value.trim() !== '' ? value.trim() : null;
}

function number(value: unknown): number | null {
  return typeof value === 'number' && Number.isFinite(value) ? value : null;
}

function coordinatesOf(feature: GeoJsonFeature): Coordinates | null {
  const props = feature.properties ?? {};
  const lat = number(props.lat);
  const lng = number(props.lon);
  if (lat !== null && lng !== null) return { lat, lng };
  const coords = feature.geometry?.coordinates;
  if (Array.isArray(coords) && number(coords[0]) !== null && number(coords[1]) !== null) {
    return { lat: coords[1] as number, lng: coords[0] as number };
  }
  return null;
}

// Geoapify lists categories such as "catering.bar" or "entertainment.culture.gallery".
// The most specific one, with its last segment turned into a label, names the place.
export function categoryLabel(categories: unknown): string | null {
  if (!Array.isArray(categories)) return null;
  const names = categories.filter((c): c is string => typeof c === 'string' && c.length > 0);
  if (names.length === 0) return null;
  const deepest = names.reduce((best, c) => (c.split('.').length > best.split('.').length ? c : best));
  const last = deepest.split('.').pop() ?? deepest;
  const words = last.replace(/_/g, ' ').trim();
  return words.charAt(0).toUpperCase() + words.slice(1);
}

function httpUrl(value: unknown): string | null {
  const raw = text(value);
  if (raw === null) return null;
  try {
    const url = new URL(raw);
    return url.protocol === 'https:' || url.protocol === 'http:' ? url.toString() : null;
  } catch {
    return null;
  }
}

// Normalizes one place to ActivitySummary. Returns null when the provider gave
// no id or no name, because a place without either cannot be shown or saved.
export function placeSummary(feature: GeoJsonFeature): ActivitySummary | null {
  const props = feature.properties ?? {};
  const placeId = text(props.place_id);
  const name = text(props.name);
  if (placeId === null || name === null) return null;

  const summary: ActivitySummary = {
    id: `${PLACE_PREFIX}${placeId}`,
    kind: 'place',
    source: 'geoapify',
    title: name,
    price: { kind: 'unknown', from: null, to: null, currency: null },
    coordinates: coordinatesOf(feature),
    imageUrl: null,
    imageCredit: null,
    startsAt: null,
    endsAt: null,
    venue: null,
    category: categoryLabel(props.categories),
    address: text(props.address_line2) ?? text(props.formatted),
    openingHours: text(props.opening_hours),
  };
  const website = httpUrl(props.website);
  if (website !== null) summary.bookingUrl = website;
  return summary;
}
