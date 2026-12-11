import { describe, expect, it } from 'vitest';
import type { Case } from './caseSchema.js';
import { isConfirmed, normalizeAnswer, resultLabel, score } from './scoring.js';

describe('score', () => {
  it('gives 110 for a clean call with no cards', () => {
    expect(score({ cost: 15 * 0, wrong: 0, nearMisses: 0 })).toBe(110);
  });

  it('gives 35 for all five cards and a right first call (GDD example)', () => {
    expect(score({ cost: 15 * 5, wrong: 0, nearMisses: 0 })).toBe(35);
  });

  it('drops the clean-call bonus after a wrong call', () => {
    expect(score({ cost: 15 * 2, wrong: 1, nearMisses: 0 })).toBe(45);
  });

  it('keeps the bonus after a near miss, minus 5', () => {
    expect(score({ cost: 15 * 1, wrong: 0, nearMisses: 1 })).toBe(90);
  });

  it('scores a transfer (three wrong calls) as 0', () => {
    expect(score({ cost: 15 * 0, wrong: 3, nearMisses: 0 })).toBe(0);
  });

  it('gives a lucky guess a quarter and no bonus', () => {
    expect(score({ cost: 15 * 0, wrong: 0, nearMisses: 0, confirmed: false })).toBe(25);
    expect(score({ cost: 15 * 1, wrong: 1, nearMisses: 0, confirmed: false })).toBe(15);
  });

  it('pays any confirmed workup without wrong calls more than a blind guess', () => {
    const blind = score({ cost: 15 * 0, wrong: 0, nearMisses: 0, confirmed: false });
    expect(score({ cost: 15 * 1, wrong: 0, nearMisses: 0 })).toBe(95);
    for (let flipped = 1; flipped <= 5; flipped++) {
      expect(score({ cost: 15 * flipped, wrong: 0, nearMisses: 0 })).toBeGreaterThan(blind);
    }
  });

  it('scores a transfer as 0 even when unconfirmed', () => {
    expect(score({ cost: 15 * 0, wrong: 3, nearMisses: 0, confirmed: false })).toBe(0);
  });
});

describe('isConfirmed', () => {
  const caseData = { decidingChecks: ['test', 'imaging'] } as unknown as Case;

  it('needs any one deciding check', () => {
    expect(isConfirmed(caseData, ['history', 'imaging'])).toBe(true);
    expect(isConfirmed(caseData, ['test'])).toBe(true);
  });

  it('is false with none of them', () => {
    expect(isConfirmed(caseData, [])).toBe(false);
    expect(isConfirmed(caseData, ['history', 'exam', 'labs'])).toBe(false);
  });
});

describe('resultLabel', () => {
  it.each([
    [110, 'Sharp call'],
    [85, 'Sharp call'],
    [84, 'Solid workup'],
    [55, 'Solid workup'],
    [54, 'Got there'],
    [0, 'Transferred'],
  ])('%i is %s', (points, label) => {
    expect(resultLabel(points)).toBe(label);
  });

  it('labels a lucky guess as one whatever it scored', () => {
    expect(resultLabel(25, { luckyGuess: true })).toBe('Lucky guess');
    expect(resultLabel(0, { luckyGuess: true })).toBe('Lucky guess');
  });
});

describe('normalizeAnswer', () => {
  it('ignores case, punctuation and extra spaces', () => {
    expect(normalizeAnswer('  Inferior   STEMI. ')).toBe('inferior stemi');
    expect(normalizeAnswer('ST-elevation MI')).toBe('st elevation mi');
  });
});
