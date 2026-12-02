import { describe, expect, it } from 'vitest';
import { normalizeAnswer, resultLabel, score } from './scoring.js';

describe('score', () => {
  it('gives 110 for a clean call with no cards', () => {
    expect(score({ flipped: 0, wrong: 0, nearMisses: 0 })).toBe(110);
  });

  it('gives 35 for all five cards and a right first call (GDD example)', () => {
    expect(score({ flipped: 5, wrong: 0, nearMisses: 0 })).toBe(35);
  });

  it('drops the clean-call bonus after a wrong call', () => {
    expect(score({ flipped: 2, wrong: 1, nearMisses: 0 })).toBe(45);
  });

  it('keeps the bonus after a near miss, minus 5', () => {
    expect(score({ flipped: 1, wrong: 0, nearMisses: 1 })).toBe(90);
  });

  it('scores a transfer (three wrong calls) as 0', () => {
    expect(score({ flipped: 0, wrong: 3, nearMisses: 0 })).toBe(0);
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
});

describe('normalizeAnswer', () => {
  it('ignores case, punctuation and extra spaces', () => {
    expect(normalizeAnswer('  Inferior   STEMI. ')).toBe('inferior stemi');
    expect(normalizeAnswer('ST-elevation MI')).toBe('st elevation mi');
  });
});
