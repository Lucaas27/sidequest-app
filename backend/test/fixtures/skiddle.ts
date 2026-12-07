// Hand-written Skiddle event search responses. The docs do not show a response,
// so the field names follow the Skiddle PHP SDK demo (eventname, venue.name,
// date, largeimageurl, link) plus the fields the adapter assumes (see
// src/providers/skiddle.ts). Names and venues are invented. No request reaches
// Skiddle in tests.

const ritzJazz = {
  id: 9001,
  eventname: 'Ritz Jazz Night',
  venue: { name: 'Fixture Ritz Hall', town: 'London', latitude: '51.50748', longitude: '-0.12790' },
  date: '2026-12-10',
  starttime: '19:40:00',
  entryprice: '22.50',
  imageurl: 'https://images.example/skiddle-jazz-small.jpg',
  largeimageurl: 'https://images.example/skiddle-jazz-large.jpg',
  link: 'https://www.skiddle.com/whats-on/London/fixture-ritz-jazz-night/9001/',
  cancelled: 0,
};

const stalls = {
  id: '9002',
  eventname: 'Riverside Market Night',
  venue: { name: 'Fixture Riverside', town: 'London', latitude: 51.5, longitude: -0.1 },
  date: '2026-12-11',
  starttime: '18:00',
  entryprice: 'Free',
  link: 'https://www.skiddle.com/whats-on/London/fixture-riverside-market/9002/',
};

export const skiddleSearchBody = {
  error: 0,
  totalcount: 2,
  results: [ritzJazz, stalls],
};

// The middle item has no event name, so it is skipped.
export const skiddleMalformedBody = {
  error: 0,
  totalcount: 2,
  results: [ritzJazz, { id: 9003, venue: { name: 'Fixture Hall' } }, stalls],
};

export const skiddleEmptyBody = { error: 0, totalcount: 0, results: [] };

export { ritzJazz as skiddleRitzJazz, stalls as skiddleStalls };
