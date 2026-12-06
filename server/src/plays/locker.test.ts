import { describe, expect, it } from 'vitest';
import { lockerGain, lockerOf, stampFor, stamps, type LockerPlay } from './locker.js';

function play(overrides: Partial<LockerPlay> = {}): LockerPlay {
  return {
    date: '2026-12-07',
    solved: true,
    flipped: 2,
    wrong: 0,
    label: 'Solid workup',
    specialty: 'cardiology',
    difficulty: 'horse',
    ...overrides,
  };
}

const earned = (plays: LockerPlay[], best = 1) =>
  lockerOf(plays, best)
    .achievements.filter((a) => a.earned)
    .map((a) => a.id);

describe('stamps', () => {
  it('has 12 stamps and maps specialties onto them', () => {
    expect(stamps).toHaveLength(12);
    expect(stampFor('Cardiology').id).toBe('cardiology');
    expect(stampFor('rheumatology').id).toBe('internal');
    expect(stampFor('something new').id).toBe('internal');
  });

  it('earns a stamp only for a solved case', () => {
    const locker = lockerOf(
      [play(), play({ specialty: 'neurology', solved: false, label: 'Transferred' })],
      2,
    );
    const got = locker.stamps.filter((s) => s.earned).map((s) => s.id);
    expect(got).toEqual(['cardiology']);
  });
});

describe('achievements', () => {
  it('starts with nothing earned and progress at zero', () => {
    const locker = lockerOf([], 0);
    expect(locker.achievements.every((a) => !a.earned && a.progress === 0)).toBe(true);
  });

  it('earns First shift and Clean call', () => {
    expect(earned([play({ flipped: 1, label: 'Sharp call' })])).toEqual([
      'first_shift',
      'clean_call',
    ]);
  });

  it('still counts a no-card solve from before deciding checks for Clean call', () => {
    const old = { date: '2026-12-05', label: 'Sharp call' };
    expect(earned([play({ ...old, flipped: 0 })])).toContain('clean_call');
    expect(earned([play({ ...old, flipped: 1 })])).not.toContain('clean_call');
  });

  it('never gives Clean call for a lucky guess', () => {
    expect(earned([play({ flipped: 0, label: 'Lucky guess' })])).not.toContain('clean_call');
  });

  it('caps progress at the target', () => {
    const locker = lockerOf([play()], 12);
    expect(locker.achievements.find((a) => a.id === 'full_week')).toMatchObject({
      progress: 7,
      earned: true,
    });
  });

  it('needs five clean solves in a row for Steady hands', () => {
    const four = [play(), play(), play({ wrong: 1 }), play(), play(), play(), play()];
    expect(earned(four)).not.toContain('steady_hands');
    expect(earned([...four, play()])).toContain('steady_hands');
  });

  it('counts solved zebras for Zebra hunter', () => {
    const zebras = Array.from({ length: 5 }, () => play({ difficulty: 'zebra' }));
    expect(earned(zebras)).toContain('zebra_hunter');
    zebras[0] = play({ difficulty: 'zebra', solved: false });
    expect(earned(zebras)).not.toContain('zebra_hunter');
  });

  it('fills the stamp card for Stamp collector', () => {
    const specialties = [
      'emergency',
      'internal medicine',
      'cardiology',
      'pulmonology',
      'gastroenterology',
      'endocrinology',
      'neurology',
      'infectious disease',
      'surgery',
      'obstetrics and gynecology',
      'pediatrics',
      'psychiatry',
    ];
    const plays = specialties.map((specialty) => play({ specialty }));
    expect(earned(plays)).toContain('stamp_collector');
    expect(earned(plays.slice(1))).not.toContain('stamp_collector');
  });
});

describe('lockerGain', () => {
  it('names a new stamp and what was unlocked', () => {
    const before = lockerOf([], 0);
    const after = lockerOf([play({ flipped: 1, label: 'Sharp call' })], 1);
    expect(lockerGain(before, after, 'cardiology')).toEqual({
      stamp: { id: 'cardiology', name: 'Cardiology', isNew: true },
      unlocked: [
        { id: 'first_shift', name: 'First shift' },
        { id: 'clean_call', name: 'Clean call' },
      ],
    });
  });

  it('a repeat stamp is not new', () => {
    const before = lockerOf([play()], 1);
    const after = lockerOf([play(), play({ date: '2026-12-02' })], 2);
    expect(lockerGain(before, after, 'cardiology').stamp.isNew).toBe(false);
  });
});
