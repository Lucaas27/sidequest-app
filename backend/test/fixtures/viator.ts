// Hand-written Viator Partner API v2 responses. The search request and product
// shape follow the partner resource centre's golden-path guide (products[] with
// productCode, title, description, images[].variants[], reviews, pricing.summary,
// productUrl). The destination, location, product-detail and schedule shapes are
// assumptions, not confirmed from the public docs (see viator.ts). Names, URLs
// and codes are invented. No request reaches Viator in tests.

const pottery = {
  productCode: 'fixture-pottery-class',
  title: 'Fixture Pottery Wheel Class',
  description: 'Two hours at the wheel with a fixture teacher. Hand-written fixture text.',
  images: [
    {
      imageSource: 'Fixture Photos',
      caption: 'Wheel and clay',
      isCover: true,
      variants: [
        { height: 100, width: 100, url: 'https://images.example/fixture-pottery-100.jpg' },
        { height: 400, width: 480, url: 'https://images.example/fixture-pottery-480.jpg' },
        { height: 900, width: 1080, url: 'https://images.example/fixture-pottery-1080.jpg' },
      ],
    },
    {
      imageSource: 'Fixture Photos',
      caption: 'Finished bowls',
      isCover: false,
      variants: [
        { height: 400, width: 480, url: 'https://images.example/fixture-bowls-480.jpg' },
        { height: 900, width: 1080, url: 'https://images.example/fixture-bowls-1080.jpg' },
      ],
    },
  ],
  reviews: {
    sources: [{ provider: 'fixture', totalCount: 312, averageRating: 4.8 }],
    totalReviews: 312,
    combinedAverageRating: 4.8,
  },
  pricing: {
    summary: { fromPrice: 42, fromPriceBeforeDiscount: 49 },
    currency: 'GBP',
  },
  // The tracking parameters are part of the link; the adapter must keep them.
  productUrl: 'https://www.viator.example/fixture-pottery-class?pid=fixture-affiliate&mcid=fixture&medium=api&campaign=sidequest',
  logistics: { start: [{ location: { ref: 'loc-fixture-1' } }] },
  destinations: [{ ref: '77', primary: true }],
  tags: [21911],
  flags: ['FREE_CANCELLATION'],
};

const walkingTour = {
  productCode: 'fixture-walking-tour',
  title: 'Fixture Riverside Walking Tour',
  description: 'A fixture walk along the river.',
  images: [],
  reviews: { sources: [], totalReviews: 0, combinedAverageRating: 0 },
  pricing: { summary: { fromPrice: 0, fromPriceBeforeDiscount: 0 }, currency: 'GBP' },
  productUrl: 'https://www.viator.example/fixture-walking-tour',
  logistics: { start: [{ location: { ref: 'loc-fixture-2' } }] },
  destinations: [{ ref: '77', primary: true }],
  tags: [],
  flags: [],
};

// A product with no code: normalization skips it.
const malformed = { title: 'Fixture product without a code', productUrl: 'https://www.viator.example/fixture-none' };

export const searchBody = {
  products: [pottery, walkingTour, malformed],
  totalCount: 3,
};

export const emptySearchBody = {
  products: [],
  totalCount: 0,
};

export const productBody = pottery;

export const scheduleBody = {
  bookableItems: [
    { startTime: '2026-12-10T10:00:00Z' },
    { startTime: '2026-12-09T14:00:00Z' },
    { startTime: 'not-a-time' },
  ],
};

export const emptyScheduleBody = { bookableItems: [] };

export const locationsBody = {
  locations: [
    { ref: 'loc-fixture-1', latitude: 51.5033, longitude: -0.1195 },
    { ref: 'loc-fixture-2', latitude: 51.5074, longitude: -0.1278 },
  ],
};

export const taxonomyBody = {
  data: [
    {
      destinationId: 77,
      destinationName: 'Fixture London',
      latitude: 51.5,
      longitude: -0.12,
      bounds: { south: 51.3, west: -0.5, north: 51.7, east: 0.3 },
    },
    { destinationId: 99, destinationName: 'Fixture Edinburgh', latitude: 55.95, longitude: -3.19 },
  ],
};
