// The mood table: which provider categories each app mood stands for. One table
// on the server, so it can change without an app release. The mood names must
// match FilterOptions.moods in the app; the test reads that list from the Dart
// source and fails when a mood is missing here.

export interface MoodCategories {
  // Geoapify Places category ids (https://apidocs.geoapify.com/docs/places/#categories).
  geoapify: readonly string[];
}

// An empty list means the mood does not narrow the category. "Solo friendly"
// works like that, as it does in the app.
export const MOOD_TABLE: Readonly<Record<string, MoodCategories>> = {
  Creative: { geoapify: ['entertainment.culture'] },
  Outdoors: { geoapify: ['leisure.park', 'natural', 'sport.climbing'] },
  'Cozy night': { geoapify: ['catering.bar', 'catering.pub'] },
  'Food & coffee': { geoapify: ['catering.cafe', 'catering.restaurant'] },
  'Solo friendly': { geoapify: [] },
};

// Used when the moods narrow nothing: the kinds of place the app is about.
export const DEFAULT_PLACE_CATEGORIES: readonly string[] = [
  'entertainment.culture',
  'leisure.park',
  'natural',
  'sport.climbing',
  'catering.bar',
  'catering.pub',
];

export function placeCategoriesFor(moods: readonly string[]): string[] {
  const categories = new Set<string>();
  for (const mood of moods) {
    for (const category of MOOD_TABLE[mood]?.geoapify ?? []) categories.add(category);
  }
  return categories.size > 0 ? [...categories] : [...DEFAULT_PLACE_CATEGORIES];
}

// Ticketmaster classification segments per mood. A mood with an empty list
// narrows nothing on Ticketmaster, as it does for Geoapify.
export const TICKETMASTER_SEGMENTS: Readonly<Record<string, readonly string[]>> = {
  Creative: ['Arts & Theatre'],
  Outdoors: ['Sports'],
  'Cozy night': ['Music'],
  'Food & coffee': [],
  'Solo friendly': [],
};

// The segments to search for, or an empty list when the moods narrow nothing.
export function ticketmasterSegmentsFor(moods: readonly string[]): string[] {
  const segments = new Set<string>();
  for (const mood of moods) {
    for (const segment of TICKETMASTER_SEGMENTS[mood] ?? []) segments.add(segment);
  }
  return [...segments];
}
