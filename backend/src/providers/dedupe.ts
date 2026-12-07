import type { ActivitySummary, ProviderId } from '../types';
import { distanceMetres } from './normalize';

// Two listings are the same event when they come from different providers,
// start within 15 minutes, have venues within 100 metres and similar names.
export const DEDUPE_TIME_MS = 15 * 60 * 1000;
export const DEDUPE_DISTANCE_M = 100;

// Ticketmaster's record wins when both list the event (its booking page is the
// one the app links to); the other provider is noted in alsoListedBy.
const PREFERENCE: Record<ProviderId, number> = { ticketmaster: 0, skiddle: 1, viator: 2, geoapify: 3 };

const STOP_WORDS = new Set(['the', 'a', 'an', 'and', 'at', 'of', 'live', 'presents', 'tickets']);

function tokens(title: string): Set<string> {
  const words = title
    .toLowerCase()
    .replace(/&/g, ' and ')
    .replace(/[^a-z0-9]+/g, ' ')
    .trim()
    .split(' ')
    .filter((w) => w !== '' && !STOP_WORDS.has(w));
  return new Set(words);
}

export function similarNames(a: string, b: string): boolean {
  const ta = tokens(a);
  const tb = tokens(b);
  if (ta.size === 0 || tb.size === 0) return false;
  let shared = 0;
  for (const t of ta) if (tb.has(t)) shared += 1;
  const jaccard = shared / (ta.size + tb.size - shared);
  return jaccard >= 0.5;
}

export function sameEvent(a: ActivitySummary, b: ActivitySummary): boolean {
  if (a.kind !== 'event' || b.kind !== 'event') return false;
  if (a.source === b.source) return false;
  if (a.startsAt === null || b.startsAt === null) return false;
  if (Math.abs(Date.parse(a.startsAt) - Date.parse(b.startsAt)) > DEDUPE_TIME_MS) return false;
  if (a.coordinates === null || b.coordinates === null) return false;
  if (distanceMetres(a.coordinates, b.coordinates) > DEDUPE_DISTANCE_M) return false;
  return similarNames(a.title, b.title);
}

// Merges cross-provider duplicates. Keeps the preferred record and lists the
// other sources in alsoListedBy. Non-events and same-provider pairs pass through.
export function dedupeEvents(items: readonly ActivitySummary[]): ActivitySummary[] {
  const out: ActivitySummary[] = [];
  for (const item of items) {
    const index = out.findIndex((kept) => sameEvent(kept, item));
    if (index === -1) {
      out.push(item);
      continue;
    }
    const kept = out[index] as ActivitySummary;
    const primary = PREFERENCE[item.source] < PREFERENCE[kept.source] ? item : kept;
    const secondary = primary === kept ? item : kept;
    const listed = [...(primary.alsoListedBy ?? []), secondary.source, ...(secondary.alsoListedBy ?? [])];
    const alsoListedBy = [...new Set(listed)].filter((source) => source !== primary.source);
    const merged: ActivitySummary = { ...primary };
    if (alsoListedBy.length > 0) merged.alsoListedBy = alsoListedBy;
    out[index] = merged;
  }
  return out;
}
