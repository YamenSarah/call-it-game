import { describe, expect, it } from 'vitest';
import { cleanName, normalizeCode, periodStart, randomCode, rank } from './leagueService.js';

describe('invite codes', () => {
  it('makes six characters from the unambiguous alphabet', () => {
    for (let i = 0; i < 50; i += 1) {
      const code = randomCode();
      expect(code).toMatch(/^[2-9A-HJKMNP-Z]{6}$/);
      expect(normalizeCode(code)).toBe(code);
    }
  });

  it('accepts lower case, spaces and dashes, and refuses anything else', () => {
    expect(normalizeCode('abc-234')).toBe('ABC234');
    expect(normalizeCode(' ab c2 34 ')).toBe('ABC234');
    expect(normalizeCode('ABC23')).toBeUndefined();
    expect(normalizeCode('ABC10O')).toBeUndefined();
    expect(normalizeCode('../../x')).toBeUndefined();
  });
});

describe('cleanName', () => {
  it('trims, folds spaces and drops control characters', () => {
    expect(cleanName('  Night \n  float\u0007 ', 32, 'Name')).toBe('Night float');
  });

  it('refuses empty and long names', () => {
    expect(() => cleanName(' ​ ', 20, 'Your name')).toThrow('Your name is empty');
    expect(() => cleanName('x'.repeat(21), 20, 'Your name')).toThrow('longer than 20');
  });
});

describe('periodStart', () => {
  it('counts a day, the ISO week from Monday, or all time', () => {
    expect(periodStart('day', '2026-12-02')).toBe('2026-12-02');
    expect(periodStart('week', '2026-12-02')).toBe('2026-11-30'); // a Wednesday
    expect(periodStart('week', '2026-11-30')).toBe('2026-11-30'); // the Monday
    expect(periodStart('week', '2026-12-06')).toBe('2026-11-30'); // the Sunday
    expect(periodStart('week', '2027-01-01')).toBe('2026-12-28'); // across a year
    expect(periodStart('all', '2026-12-02')).toBeNull();
  });
});

describe('rank', () => {
  const total = (playerId: string, score: number, solved: number, played: number) => ({
    playerId,
    displayName: playerId.toUpperCase(),
    score,
    solved,
    played,
  });

  it('orders by score, then solved, then fewer played, and shares tied ranks', () => {
    const rows = rank(
      [
        total('a', 80, 1, 1),
        total('b', 160, 2, 2),
        total('c', 80, 1, 1),
        total('d', 80, 1, 2),
        total('e', 0, 0, 0),
      ],
      'c',
    );
    expect(rows.map((row) => [row.rank, row.name, row.you])).toEqual([
      [1, 'B', false],
      [2, 'A', false],
      [2, 'C', true],
      [4, 'D', false],
      [5, 'E', false],
    ]);
  });
});
