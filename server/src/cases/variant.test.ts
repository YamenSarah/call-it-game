import { describe, expect, it } from 'vitest';
import { MemoryStore } from '../db/memoryStore.js';
import { PlayService } from '../plays/playService.js';
import { type Case, caseSchema, toCaseView } from './caseSchema.js';
import { FileCaseStore } from './caseStore.js';
import { isFriday, variantOf } from './variant.js';

function makeCase(overrides: Partial<Case> & { id: string }): Case {
  return caseSchema.parse({
    version: 1,
    status: 'approved',
    specialty: 'neurology',
    difficulty: 'zebra',
    patient: { age: 40, sex: 'female' },
    chiefComplaint: 'A test patient',
    vitals: { HR: '80' },
    cards: ['history', 'exam', 'labs', 'imaging', 'test'].map((type) => ({
      type,
      label: type,
      finding: `the ${type} clue`,
      keyClue: 'clue',
    })),
    decidingChecks: ['history'],
    answers: { accepted: ['answer'] },
    diagnosis: 'Answer',
    pearl: 'A pearl.',
    author: 'Test',
    reviewers: [],
    sources: ['A source'],
    ...overrides,
  });
}

const zebra = makeCase({ id: 'zebra' });
const FRIDAY = '2026-12-04';
const SATURDAY = '2026-12-05';

describe('variantOf', () => {
  it('knows Fridays', () => {
    expect(isFriday(FRIDAY)).toBe(true);
    expect(isFriday(SATURDAY)).toBe(false);
    expect(isFriday('not a date')).toBe(false);
  });

  it('makes a Friday zebra a Zebra Friday with 3 tokens and 1.5x', () => {
    expect(variantOf(zebra, FRIDAY)).toEqual({
      id: 'zebraFriday',
      tokens: 3,
      budget: 40,
      multiplier: 1.5,
    });
    expect(toCaseView(zebra, 'p', FRIDAY)).toMatchObject({ variant: 'zebraFriday', tokens: 3 });
  });

  it('leaves horses and other days alone', () => {
    expect(variantOf(makeCase({ id: 'h', difficulty: 'horse' }), FRIDAY).id).toBe('daily');
    expect(variantOf(zebra, SATURDAY)).toEqual({
      id: 'daily',
      tokens: 5,
      budget: 60,
      multiplier: 1,
    });
  });
});

describe('Zebra Friday plays', () => {
  async function friday() {
    const store = new MemoryStore();
    const plays = new PlayService(FileCaseStore.fromCases([zebra]), store, {
      now: () => new Date(`${FRIDAY}T15:00:00Z`),
    });
    const playerId = await store.createPlayer();
    const { play } = await plays.start(playerId, FRIDAY);
    return { plays, playerId, playId: play.id };
  }

  it('multiplies the score but labels the raw score', async () => {
    const { plays, playerId, playId } = await friday();
    await plays.flip(playerId, playId, 'history');
    const outcome = await plays.call(playerId, playId, 'answer', []);
    // Raw 95 (Sharp call), paid 143.
    expect(outcome.debrief).toMatchObject({ score: 143, label: 'Sharp call', xpGained: 143 });
  });

  it('allows only 3 flips, however many the call claims', async () => {
    const { plays, playerId, playId } = await friday();
    for (const card of ['history', 'exam', 'labs'] as const) {
      await plays.flip(playerId, playId, card);
    }
    await expect(plays.flip(playerId, playId, 'imaging')).rejects.toThrow(/No tokens/);
    const outcome = await plays.call(playerId, playId, 'answer', ['imaging', 'test']);
    // Three flips: raw 100 - 45 + 10 = 65, paid 98.
    expect(outcome.debrief).toMatchObject({ score: 98, label: 'Solid workup' });
  });
});
