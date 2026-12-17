// Types that mirror the schemas in openapi.yaml. Keep the two in step.

export type ProviderId = 'viator' | 'ticketmaster' | 'skiddle' | 'geoapify';
export type ActivityKind = 'experience' | 'event' | 'place';
export type SourceStatus = 'ok' | 'cached' | 'degraded' | 'off';
export type When = 'tonight' | 'tomorrow' | 'weekend';

export interface Coordinates {
  lat: number;
  lng: number;
}

export interface Price {
  kind: 'range' | 'free' | 'unknown';
  from: number | null;
  to: number | null;
  currency: string | null;
}

export interface FeaturedImage {
  url: string;
  width: number;
  height: number;
}

export interface ActivitySummary {
  id: string;
  kind: ActivityKind;
  source: ProviderId;
  title: string;
  rating?: number | null;
  price: Price;
  coordinates: Coordinates | null;
  bookingUrl?: string;
  imageUrl: string | null;
  imageCredit: string | null;
  // A small photo for list rows, when the provider offers one.
  thumbnailUrl?: string;
  // A photo with sizes the provider states, for the one large photo on Discover.
  featuredImage?: FeaturedImage;
  startsAt: string | null;
  endsAt: string | null;
  venue: string | null;
  category: string | null;
  address: string | null;
  openingHours: string | null;
  // Events only: other providers that listed the same event, merged into this record.
  alsoListedBy?: ProviderId[];
}

export interface TimeSlot {
  startsAt: string;
  available: boolean | null;
  priceFrom: number | null;
}

export interface ActivityDetail extends ActivitySummary {
  description: string | null;
  durationMinutes: number | null;
  groupSize: number | null;
  skillLevel: string | null;
  inclusions: string[];
  rating: number | null;
  reviewCount: number | null;
  hostName: string | null;
  timeSlots: TimeSlot[];
  photos: string[];
}

export interface ActivityQuery {
  lat: number;
  lng: number;
  radiusMi?: number;
  when?: When;
  from?: string;
  until?: string;
  maxPrice?: number;
  moods: string[];
  q?: string;
  category?: string;
}

export interface ErrorBody {
  error: { code: 'bad_request' | 'unauthorized' | 'auth_not_configured' | 'sync_not_configured' | 'not_found' | 'method_not_allowed' | 'not_implemented' | 'internal' | 'update_required' | 'rate_limited'; message: string };
}
