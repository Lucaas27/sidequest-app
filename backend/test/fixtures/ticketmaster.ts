// Hand-written Ticketmaster Discovery v2 responses, shaped after the public
// reference (events.json: `_embedded.events`, `_embedded.venues`, `dates`,
// `images`, `priceRanges`; an empty result has `page` and no `_embedded`).
// Names, venues and URLs are invented. No request reaches Ticketmaster in tests.

const jazz = {
  id: 'fixture-jazz-ritz',
  name: 'Jazz at the Ritz',
  url: 'https://www.ticketmaster.co.uk/event/fixture-jazz-ritz',
  images: [
    { ratio: '3_2', url: 'https://images.example/fixture-jazz-small.jpg', width: 305, height: 203 },
    { ratio: '16_9', url: 'https://images.example/fixture-jazz-large.jpg', width: 1024, height: 576 },
  ],
  dates: {
    start: { localDate: '2026-12-10', localTime: '19:30:00', dateTime: '2026-12-10T19:30:00Z' },
    status: { code: 'onsale' },
  },
  classifications: [{ segment: { name: 'Music' }, genre: { name: 'Jazz' } }],
  priceRanges: [{ type: 'standard', currency: 'GBP', min: 20, max: 45 }],
  _embedded: {
    venues: [
      {
        name: 'Fixture Ritz Hall',
        location: { longitude: '-0.12785', latitude: '51.50745' },
        address: { line1: 'Fixture Street 1' },
        city: { name: 'London' },
      },
    ],
  },
};

const comedy = {
  id: 'fixture-comedy-gala',
  name: 'Comedy Gala',
  url: 'https://www.ticketmaster.co.uk/event/fixture-comedy-gala',
  images: [{ ratio: '16_9', url: 'https://images.example/fixture-comedy.jpg', width: 640, height: 360 }],
  dates: { start: { localDate: '2026-12-12', localTime: '20:00:00', dateTime: '2026-12-12T20:00:00Z' } },
  classifications: [{ segment: { name: 'Arts & Theatre' } }],
  _embedded: {
    venues: [{ name: 'Fixture Comedy Club', location: { longitude: '-0.1', latitude: '51.52' } }],
  },
};

// A free event with no priceRanges block at all.
const market = {
  id: 'fixture-free-market',
  name: 'Free Winter Market',
  dates: { start: { localDate: '2026-12-13', dateTime: '2026-12-13T10:00:00Z' } },
  priceRanges: [{ type: 'standard', currency: 'GBP', min: 0, max: 0 }],
  _embedded: { venues: [{ name: 'Fixture Square', location: { longitude: '-0.09', latitude: '51.51' } }] },
};

export const ticketmasterSearchBody = {
  _embedded: { events: [jazz, comedy, market] },
  page: { size: 50, totalElements: 3, totalPages: 1, number: 0 },
};

// The middle item has no name, so it is malformed and must be skipped.
export const ticketmasterMalformedBody = {
  _embedded: { events: [jazz, { id: 'fixture-no-name', dates: {} }, comedy] },
  page: { size: 50, totalElements: 3, totalPages: 1, number: 0 },
};

export const ticketmasterEmptyBody = {
  page: { size: 50, totalElements: 0, totalPages: 0, number: 0 },
};

export const ticketmasterEventBody = jazz;

export { jazz as ticketmasterJazz };
