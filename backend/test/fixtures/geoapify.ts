// Hand-written Geoapify responses, shaped after the public docs
// (Places: GeoJSON FeatureCollection with properties and a Point geometry;
// reverse geocoding: the same envelope with neighbourhood and city fields).
// Names and addresses are invented. No request reaches Geoapify in tests.

export const placesSearchBody = {
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: {
        name: 'Fixture Riverside Park',
        place_id: 'fixture-riverside-park',
        categories: ['leisure', 'leisure.park'],
        address_line2: 'Fixture Road, London',
        formatted: 'Fixture Riverside Park, Fixture Road, London',
        lat: 51.5,
        lon: -0.12,
        website: 'https://park.example/fixture',
        opening_hours: '24/7',
      },
      geometry: { type: 'Point', coordinates: [-0.12, 51.5] },
    },
    {
      type: 'Feature',
      properties: {
        name: 'Fixture Climbing Wall',
        place_id: 'fixture-climbing-wall',
        categories: ['sport', 'sport.climbing'],
        address_line2: '2 Fixture Street, London',
        lat: 51.51,
        lon: -0.11,
      },
      geometry: { type: 'Point', coordinates: [-0.11, 51.51] },
    },
  ],
};

export const reverseBody = {
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: {
        neighbourhood: 'Fixture Quarter',
        suburb: 'Fixture Suburb',
        city: 'London',
        country: 'United Kingdom',
        lat: 51.5,
        lon: -0.12,
      },
      geometry: { type: 'Point', coordinates: [-0.12, 51.5] },
    },
  ],
};

export const placeDetailsBody = {
  type: 'FeatureCollection',
  features: [placesSearchBody.features[0]],
};
