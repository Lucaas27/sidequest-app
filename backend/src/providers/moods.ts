// The mood table: which provider categories each app mood stands for. One table
// on the server, so it can change without an app release. The mood names must
// match FilterOptions.moods in the app; the test reads that list from the Dart
// source and fails when a mood is missing here.

export interface MoodCategories {
  // Geoapify Places category ids (https://apidocs.geoapify.com/docs/places/#categories).
  geoapify: readonly string[];
  // Viator tag ids (numeric, from Viator's tag taxonomy). Empty until those ids
  // are confirmed on a live key run: the tag taxonomy is not in the public docs
  // this repo was built from. A mood with no ids narrows nothing on Viator.
  viator: readonly number[];
}

// An empty list means the mood does not narrow the category.
export const MOOD_TABLE: Readonly<Record<string, MoodCategories>> = {
  Creative: { geoapify: ['entertainment.culture'], viator: [] },
  Outdoors: { geoapify: ['leisure.park', 'natural'], viator: [] },
  'Cozy night': { geoapify: ['catering.bar', 'catering.pub'], viator: [] },
  'Food & coffee': { geoapify: ['catering.cafe', 'catering.restaurant'], viator: [] },
  'Solo friendly': { geoapify: ['catering.cafe', 'entertainment.culture', 'leisure.park'], viator: [] },
};

// Used when the moods narrow nothing: the kinds of place the app is about.
export const DEFAULT_PLACE_CATEGORIES: readonly string[] = [
  'entertainment.culture',
  'leisure.park',
  'natural',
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
  'Solo friendly': ['Arts & Theatre'],
};

// The segments to search for, or an empty list when the moods narrow nothing.
export function ticketmasterSegmentsFor(moods: readonly string[]): string[] {
  if (moods.some((mood) => !TICKETMASTER_SEGMENTS[mood]?.length)) return [];
  const segments = new Set<string>();
  for (const mood of moods) {
    for (const segment of TICKETMASTER_SEGMENTS[mood] ?? []) segments.add(segment);
  }
  return [...segments];
}

// Some providers do not expose a usable type. Approximate those results from
// their title and category; unknown titles are excluded when a mood is active.
const TITLE_TERMS: Readonly<Record<string, RegExp>> = {
  Creative: /\b(art|arts|craft|painting|pottery|ceramic|gallery|museum|theatre|theater|music|workshop)\b/i,
  Outdoors: /\b(outdoor|outdoors|park|garden|walk|walking|hike|hiking|cycling|nature|sport|sports)\b/i,
  'Cozy night': /\b(bar|pub|wine|cocktail|jazz|music|concert|cinema|film|comedy)\b/i,
  'Food & coffee': /\b(food|coffee|cafe|café|restaurant|dining|dinner|brunch|tea|tasting|cooking)\b/i,
  'Solo friendly': /\b(cafe|café|coffee|museum|gallery|art|craft|workshop|park|garden|walk|walking|tour)\b/i,
};

export function matchesMoodTitle(moods: readonly string[], title: string, category: string | null): boolean {
  return moods.some((mood) => TITLE_TERMS[mood]?.test(`${title} ${category ?? ''}`) ?? false);
}

// The Viator tag ids the moods narrow to. Empty when the moods narrow nothing.
export function viatorTagsFor(moods: readonly string[]): number[] {
  const tags = new Set<number>();
  for (const mood of moods) {
    for (const tag of MOOD_TABLE[mood]?.viator ?? []) tags.add(tag);
  }
  return [...tags];
}
