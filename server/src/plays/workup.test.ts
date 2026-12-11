import { describe, expect, it } from 'vitest';
import { type Case, caseSchema, toCaseView } from '../cases/caseSchema.js';
import type { CaseStore } from '../cases/caseStore.js';
import { withinBudget } from '../cases/scoring.js';
import { workupCatalog } from '../cases/workupCatalog.js';
import { MemoryStore } from '../db/memoryStore.js';
import { PlayService } from './playService.js';

const TODAY = '2026-12-02';
const FRIDAY = '2026-12-04';

function pickCase(overrides: Partial<Case> = {}): Case {
  return caseSchema.parse({
    id: 'pick',
    version: 1,
    status: 'approved',
    specialty: 'surgery',
    difficulty: 'horse',
    patient: { age: 22, sex: 'male' },
    chiefComplaint: '22-year-old man with belly pain',
    vitals: { HR: '98' },
    workup: {
      results: {
        'history.onset': 'Started around the navel, moved to the right.',
        'exam.abdomen': 'Tender at McBurney point.',
        'labs.cbc': 'White cells 14.8.',
        'imaging.ct_abdomen': 'Dilated appendix.',
      },
      helpful: [
        'history.onset',
        'exam.abdomen',
        'labs.cbc',
        'test.urine_dip',
        'imaging.ct_abdomen',
      ],
      decidingChecks: ['imaging.ct_abdomen'],
      differentials: [
        { name: 'Kidney stone', ruledOutBy: ['test.urine_dip', 'imaging.ct_abdomen'] },
        { name: 'Testicular torsion', ruledOutBy: ['exam.abdomen'] },
      ],
    },
    answers: { accepted: ['appendicitis'] },
    diagnosis: 'Acute appendicitis',
    pearl: 'A pearl.',
    author: 'Test',
    reviewers: [],
    sources: ['A source'],
    ...overrides,
  });
}

function service(caseData: Case = pickCase()) {
  const cases: CaseStore = {
    get: (id) => Promise.resolve(id === caseData.id ? caseData : undefined),
    forDate: () => Promise.resolve(caseData),
  };
  const store = new MemoryStore();
  const plays = new PlayService(cases, store, { now: () => new Date(`${TODAY}T12:00:00Z`) });
  return { plays, store };
}

async function started(caseData?: Case, date = TODAY) {
  const { plays, store } = service(caseData);
  const player = await store.createPlayer();
  const { play } = await plays.start(player, date);
  return { plays, player, playId: play.id };
}

describe('pick-mode cases', () => {
  it('refuses unknown items, missing required items and mixed modes', () => {
    const base = pickCase();
    const withWorkup = (workup: object) => ({ ...base, workup: { ...base.workup, ...workup } });
    expect(() =>
      caseSchema.parse(withWorkup({ results: { 'history.onset': 'x', 'labs.nope': 'x' } })),
    ).toThrow(/unknown workup item labs.nope/);
    expect(() => caseSchema.parse(withWorkup({ results: { 'labs.cbc': 'x' } }))).toThrow(
      /history.onset/,
    );
    expect(() => caseSchema.parse(withWorkup({ helpful: ['labs.cbc'] }))).toThrow(
      /must be helpful/,
    );
    expect(() => caseSchema.parse({ ...base, decidingChecks: ['test'] })).toThrow(/pick-mode/);
    expect(() =>
      caseSchema.parse(
        withWorkup({ differentials: [{ name: 'Gout', ruledOutBy: ['test.joint_aspirate'] }] }),
      ),
    ).toThrow(/rules out Gout/);
  });

  it('sends the menu and the budget but no results', () => {
    const view = toCaseView(pickCase(), 'p', TODAY);
    expect(view).toMatchObject({ mode: 'pick', budget: 60 });
    expect(view.menu).toHaveLength(workupCatalog.items.length);
    expect(view.cards.map((card) => card.label)).toEqual([
      'History',
      'Exam',
      'Labs',
      'Imaging',
      'Tests',
    ]);
    expect(JSON.stringify(view)).not.toContain('Dilated appendix');
    expect(JSON.stringify(view)).not.toContain('normal');
  });

  it('gives a zebra on a Friday 40 minutes', () => {
    const view = toCaseView(pickCase({ difficulty: 'zebra' }), 'p', FRIDAY);
    expect(view).toMatchObject({ variant: 'zebraFriday', budget: 40 });
  });

  it('returns the case result or the normal one, and charges each item once', async () => {
    const { plays, player, playId } = await started();
    const first = await plays.order(player, playId, ['labs.cbc', 'labs.lipase']);
    expect(first.minutes).toBe(6);
    expect(first.orders.map((order) => order.result)).toEqual([
      'White cells 14.8.',
      'Lipase 32 U/L (normal under 60).',
    ]);
    const again = await plays.order(player, playId, ['labs.cbc', 'imaging.ct_abdomen']);
    expect(again.minutes).toBe(18);
    expect(again.orders.map((order) => order.item)).toEqual([
      'labs.cbc',
      'labs.lipase',
      'imaging.ct_abdomen',
    ]);
  });

  it('uses the patient sex for normal results', async () => {
    const { plays, player, playId } = await started(
      pickCase({ patient: { age: 30, sex: 'female' } }),
    );
    const { orders } = await plays.order(player, playId, ['imaging.us_pelvis']);
    expect(orders[0]?.result).toContain('uterus');
  });

  it('refuses an order past the budget or an unknown item', async () => {
    const { plays, player, playId } = await started();
    await plays.order(player, playId, [
      'imaging.ct_abdomen',
      'imaging.ct_head',
      'imaging.ct_chest',
      'imaging.echo',
      'imaging.us_abdomen',
    ]);
    await expect(plays.order(player, playId, ['imaging.mri_brain'])).rejects.toThrow(
      /Not enough time/,
    );
    await expect(plays.order(player, playId, ['labs.nope'])).rejects.toThrow(/Unknown workup/);
  });

  it('scores minutes spent and names what the workup missed or wasted', async () => {
    const { plays, player, playId } = await started();
    await plays.order(player, playId, ['history.onset', 'labs.troponin', 'imaging.ct_abdomen']);
    const outcome = await plays.call(player, playId, 'appendicitis', []);
    // 2 + 3 + 12 minutes: 100 - 17 + 10.
    expect(outcome.debrief).toMatchObject({
      score: 93,
      label: 'Sharp call',
      luckyGuess: false,
      minutes: 17,
      decidingChecks: [{ type: 'imaging', label: 'CT abdomen' }],
      notRuledOut: ['Testicular torsion'],
      notNeeded: ['Troponin'],
    });
  });

  it('refuses a card flip, so a play never holds a bare card type', async () => {
    const { plays, player, playId } = await started();
    await expect(plays.flip(player, playId, 'history')).rejects.toThrow(/no cards to flip/);
  });

  it('counts the cards used, not the items, for the locker', async () => {
    const { plays, store } = service();
    const player = await store.createPlayer();
    const { play } = await plays.start(player, TODAY);
    await plays.order(player, play.id, ['imaging.ct_abdomen', 'imaging.us_abdomen']);
    await plays.call(player, play.id, 'appendicitis', []);
    expect((await store.getPlay(play.id))?.flipped).toBe(1);
  });

  it('counts a right call before any deciding check as a lucky guess', async () => {
    const { plays, player, playId } = await started();
    await plays.order(player, playId, ['exam.abdomen']);
    const outcome = await plays.call(player, playId, 'appendicitis', []);
    expect(outcome.debrief).toMatchObject({ luckyGuess: true, score: 25, label: 'Lucky guess' });
  });

  it('counts orders sent with the call, within the budget', async () => {
    const { plays, player, playId } = await started();
    const outcome = await plays.call(player, playId, 'appendicitis', [
      'imaging.ct_abdomen',
      'labs.nope',
    ]);
    expect(outcome.debrief).toMatchObject({ score: 98, luckyGuess: false });
  });

  it('resumes with the orders and their results', async () => {
    const { plays, store } = service();
    const player = await store.createPlayer();
    const { play } = await plays.start(player, TODAY);
    await plays.order(player, play.id, ['labs.cbc']);
    const { progress } = await plays.start(player, TODAY);
    expect(progress.flipped).toEqual([]);
    expect(progress.orders).toEqual([
      {
        item: 'labs.cbc',
        card: 'labs',
        label: 'Blood count',
        minutes: 3,
        result: 'White cells 14.8.',
      },
    ]);
  });
});

describe('withinBudget', () => {
  it('skips repeats, unknown items and anything past the budget', () => {
    expect(
      withinBudget(['labs.cbc'], ['labs.cbc', 'x.y', 'imaging.ct_head', 'labs.lipase'], 16),
    ).toEqual(['labs.cbc', 'imaging.ct_head']);
  });
});
