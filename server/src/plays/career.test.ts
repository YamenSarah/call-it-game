import { describe, expect, it } from 'vitest';
import { careerFor, rankFor, ranks, xpOf } from './career.js';

describe('career', () => {
  it('climbs the GDD ladder in order', () => {
    expect(ranks.map((rank) => rank.xp)).toEqual([0, 1000, 3000, 6000, 10000, 16000, 25000]);
  });

  it.each([
    [0, 'ms3'],
    [999, 'ms3'],
    [1000, 'intern'],
    [2999, 'intern'],
    [3000, 'resident'],
    [24_999, 'attending'],
    [90_000, 'head'],
  ])('%i XP is %s', (xp, id) => {
    expect(rankFor(xp).id).toBe(id);
  });

  it('names the next rank, and none at the top', () => {
    expect(careerFor(640).next?.id).toBe('intern');
    expect(careerFor(30_000).next).toBeNull();
  });

  it('adds scores as XP, ignoring unfinished plays', () => {
    expect(xpOf([95, null, 0, 35])).toBe(130);
  });
});
