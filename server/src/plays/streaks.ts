/**
 * Shift streak (GDD, "Progression"): consecutive days with a finished case.
 * One free call-out per ISO week covers a single missed day, because
 * clinicians work nights and weekends. Two missed days in a row always break
 * the streak. Pure functions over YYYY-MM-DD strings, no I/O.
 */

const DAY_MS = 86_400_000;

export function dayNumber(date: string): number {
  return Math.floor(Date.parse(`${date}T00:00:00Z`) / DAY_MS);
}

/** ISO week key ("2026-W49") of a day number, so call-outs reset each Monday. */
export function isoWeek(day: number): string {
  const date = new Date(day * DAY_MS);
  const weekday = (date.getUTCDay() + 6) % 7; // Monday = 0
  const thursday = new Date((day - weekday + 3) * DAY_MS);
  const year = thursday.getUTCFullYear();
  const firstThursday = dayNumber(`${year}-01-04`);
  const firstMonday = firstThursday - ((new Date(firstThursday * DAY_MS).getUTCDay() + 6) % 7);
  const week = Math.floor((day - weekday - firstMonday) / 7) + 1;
  return `${year}-W${String(week).padStart(2, '0')}`;
}

export interface Streaks {
  current: number;
  best: number;
  /** Whether a missed day this week would still be covered by a call-out. */
  callOutAvailable: boolean;
}

/**
 * [playedDates] are the days with a finished case; [today] is the player's
 * local date. Today not being played yet does not break the streak.
 */
export function computeStreaks(playedDates: readonly string[], today: string): Streaks {
  const days = [...new Set(playedDates.map(dayNumber))].sort((a, b) => a - b);
  const todayNumber = dayNumber(today);

  let best = 0;
  let run = 0;
  let previous: number | undefined;
  /** Weeks whose call-out the current run already spent. */
  let spent = new Set<string>();

  for (const day of days) {
    if (day > todayNumber) break;
    const gap = previous === undefined ? undefined : day - previous;
    if (gap === 1) {
      run += 1;
    } else if (gap === 2 && !spent.has(isoWeek(day - 1))) {
      spent.add(isoWeek(day - 1));
      run += 1;
    } else {
      run = 1;
      spent = new Set();
    }
    previous = day;
    best = Math.max(best, run);
  }

  let current = 0;
  if (previous !== undefined) {
    const sinceLast = todayNumber - previous;
    const yesterdayWeek = isoWeek(todayNumber - 1);
    if (sinceLast <= 1) current = run;
    else if (sinceLast === 2 && !spent.has(yesterdayWeek)) {
      // Yesterday's miss uses up that week's call-out.
      current = run;
      spent.add(yesterdayWeek);
    }
  }

  const thisWeek = isoWeek(todayNumber);
  const callOutAvailable = current === 0 || !spent.has(thisWeek);
  return { current, best, callOutAvailable };
}
