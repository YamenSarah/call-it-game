import { describe, expect, it } from 'vitest';
import { computeStreaks, dayNumber, isoWeek } from './streaks.js';

describe('isoWeek', () => {
  it.each([
    ['2026-12-02', '2026-W49'], // Wednesday
    ['2026-11-30', '2026-W49'], // Monday
    ['2026-12-06', '2026-W49'], // Sunday
    ['2026-12-07', '2026-W50'],
    ['2027-01-01', '2026-W53'], // Friday belongs to the last week of 2026
    ['2027-01-04', '2027-W01'],
    ['2024-12-30', '2025-W01'],
  ])('%s is in %s', (date, week) => {
    expect(isoWeek(dayNumber(date))).toBe(week);
  });
});

describe('computeStreaks', () => {
  it('is zero with no plays', () => {
    expect(computeStreaks([], '2026-12-02')).toEqual({
      current: 0,
      best: 0,
      callOutAvailable: true,
    });
  });

  it('counts consecutive days ending today', () => {
    const streaks = computeStreaks(['2026-11-30', '2026-12-01', '2026-12-02'], '2026-12-02');
    expect(streaks).toMatchObject({ current: 3, best: 3 });
  });

  it('keeps the streak alive while today is not played yet', () => {
    expect(computeStreaks(['2026-11-30', '2026-12-01'], '2026-12-02').current).toBe(2);
  });

  it('covers one missed day with the weekly call-out', () => {
    // Missed Tuesday Dec 1 (week 49).
    const streaks = computeStreaks(['2026-11-29', '2026-11-30', '2026-12-02'], '2026-12-02');
    expect(streaks).toEqual({ current: 3, best: 3, callOutAvailable: false });
  });

  it('keeps the streak alive across a missed yesterday while the call-out is unused', () => {
    expect(computeStreaks(['2026-11-29', '2026-11-30'], '2026-12-02')).toEqual({
      current: 2,
      best: 2,
      callOutAvailable: false,
    });
  });

  it('allows only one call-out per ISO week', () => {
    // Misses Dec 1 and Dec 3, both in week 49.
    const streaks = computeStreaks(
      ['2026-11-30', '2026-12-02', '2026-12-04', '2026-12-05'],
      '2026-12-05',
    );
    expect(streaks).toMatchObject({ current: 2, best: 2 });
  });

  it('gives a fresh call-out in the next week', () => {
    // Misses Dec 3 (week 49) and Dec 8 (week 50).
    const streaks = computeStreaks(
      ['2026-12-02', '2026-12-04', '2026-12-05', '2026-12-06', '2026-12-07', '2026-12-09'],
      '2026-12-09',
    );
    expect(streaks).toMatchObject({ current: 6, best: 6, callOutAvailable: false });
  });

  it('breaks after two missed days in a row but remembers the best run', () => {
    const streaks = computeStreaks(
      ['2026-11-20', '2026-11-21', '2026-11-22', '2026-11-23', '2026-11-27'],
      '2026-11-27',
    );
    expect(streaks).toMatchObject({ current: 1, best: 4 });
  });

  it('is zero once the player has been away two days', () => {
    expect(computeStreaks(['2026-11-28', '2026-11-29'], '2026-12-02').current).toBe(0);
  });

  it('ignores duplicate dates and dates after today', () => {
    const streaks = computeStreaks(['2026-12-01', '2026-12-01', '2026-12-03'], '2026-12-02');
    expect(streaks).toMatchObject({ current: 1, best: 1 });
  });
});
