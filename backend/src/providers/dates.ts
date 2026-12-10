import type { ActivityQuery, When } from '../types';
import { LAUNCH_TIME_ZONE } from './market';

// Date windows for event searches, worked out in the launch time zone
// (Europe/London) so "tonight" and "weekend" mean what a UK user expects.

export interface DateWindow {
  from: Date;
  to: Date;
}

// Used when the query gives no `when`: the next 30 days.
export const DEFAULT_WINDOW_DAYS = 30;

interface Wall {
  year: number;
  month: number; // 1-12
  day: number;
  hour: number;
  minute: number;
  second: number;
}

const formatter = new Intl.DateTimeFormat('en-GB', {
  timeZone: LAUNCH_TIME_ZONE,
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
  hour: '2-digit',
  minute: '2-digit',
  second: '2-digit',
  hourCycle: 'h23',
});

// The London wall-clock reading of an instant.
function wallOf(instant: Date): Wall {
  const parts: Record<string, number> = {};
  for (const part of formatter.formatToParts(instant)) {
    if (part.type !== 'literal') parts[part.type] = Number(part.value);
  }
  return {
    year: parts.year ?? 0,
    month: parts.month ?? 1,
    day: parts.day ?? 1,
    hour: parts.hour ?? 0,
    minute: parts.minute ?? 0,
    second: parts.second ?? 0,
  };
}

// The instant at which London's wall clock reads the given local time.
export function londonInstant(year: number, month: number, day: number, hour = 0, minute = 0): Date {
  const target = Date.UTC(year, month - 1, day, hour, minute, 0);
  const offsetAt = (ms: number) => {
    const w = wallOf(new Date(ms));
    return Date.UTC(w.year, w.month - 1, w.day, w.hour, w.minute, w.second) - ms;
  };
  const first = target - offsetAt(target);
  return new Date(target - offsetAt(first));
}

// Calendar day arithmetic on (year, month, day) with no time zone involved.
function addDays(year: number, month: number, day: number, days: number): { year: number; month: number; day: number } {
  const d = new Date(Date.UTC(year, month - 1, day + days));
  return { year: d.getUTCFullYear(), month: d.getUTCMonth() + 1, day: d.getUTCDate() };
}

function weekdayOf(year: number, month: number, day: number): number {
  return new Date(Date.UTC(year, month - 1, day)).getUTCDay(); // 0 = Sunday
}

export function windowFor(when: When | undefined, now: Date): DateWindow {
  const today = wallOf(now);
  const midnight = (offset: number) => {
    const d = addDays(today.year, today.month, today.day, offset);
    return londonInstant(d.year, d.month, d.day);
  };

  switch (when) {
    case 'tonight':
      return { from: now, to: midnight(1) };
    case 'tomorrow':
      return { from: midnight(1), to: midnight(2) };
    case 'weekend': {
      // The weekend that is running, or the next one: Friday to Monday midnight.
      const w = weekdayOf(today.year, today.month, today.day);
      const startOffset = w === 0 || w === 5 || w === 6 ? 0 : 5 - w;
      const startWeekday = (w + startOffset) % 7;
      const endOffset = startOffset + (startWeekday === 0 ? 1 : startWeekday === 6 ? 2 : 3);
      return { from: midnight(startOffset), to: midnight(endOffset) };
    }
    default:
      return { from: now, to: new Date(now.getTime() + DEFAULT_WINDOW_DAYS * 86400000) };
  }
}

// Ticketmaster wants UTC without milliseconds: 2026-12-10T19:00:00Z.
export function utcSeconds(instant: Date): string {
  return instant.toISOString().replace(/\.\d{3}Z$/, 'Z');
}

// Skiddle wants London calendar dates, YYYY-MM-DD. The window's end is exclusive, so the last day is the day before it.
export function londonDay(instant: Date): string {
  const w = wallOf(instant);
  return `${w.year}-${String(w.month).padStart(2, '0')}-${String(w.day).padStart(2, '0')}`;
}

export function lastDayOf(window: DateWindow): string {
  return londonDay(new Date(window.to.getTime() - 1));
}

// Explicit UTC instants preserve the device's local calendar window.
export function queryWindow(query: ActivityQuery, now: Date): DateWindow {
  if (query.from && query.until) return { from: new Date(query.from), to: new Date(query.until) };
  return windowFor(query.when, now);
}
