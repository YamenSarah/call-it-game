import type { DiagnosisList } from '../diagnoses/diagnosisList.js';
import type { Case } from './caseSchema.js';
import { workupCatalog } from './workupCatalog.js';

/**
 * Pure game rules from the GDD ("Case structure and scoring rules").
 * Keep this file free of I/O so it stays trivially testable.
 */

export type Verdict = 'correct' | 'nearMiss' | 'wrong';

export const MAX_WRONG_CALLS = 3;

/**
 * Lower-case, drop accents, punctuation and extra spaces, and fold British
 * "ae"/"oe" to "e", so "Inferior STEMI." matches and "haemorrhage" matches
 * "hemorrhage". The app's diagnosis search folds the same way.
 */
export function normalizeAnswer(answer: string): string {
  return answer
    .toLowerCase()
    .normalize('NFKD')
    .replace(/\p{M}/gu, '')
    .replace(/[^\p{L}\p{N}\s]/gu, ' ')
    .replace(/ae|oe/g, 'e')
    .replace(/\s+/g, ' ')
    .trim();
}

function verdictFor(caseData: Case, given: readonly string[]): Verdict {
  const matches = (answers: string[]) =>
    answers.some((answer) => given.includes(normalizeAnswer(answer)));
  if (matches(caseData.answers.accepted)) return 'correct';
  if (matches(caseData.answers.nearMiss)) return 'nearMiss';
  return 'wrong';
}

/**
 * The case's own answer lists decide first. Only an answer they don't list is
 * read through the diagnosis list: if it is a name or alias there, the
 * entry's other names are tried too, so a synonym the author didn't list
 * still counts.
 */
export function judgeAnswer(caseData: Case, answer: string, diagnoses?: DiagnosisList): Verdict {
  const given = normalizeAnswer(answer);
  const direct = verdictFor(caseData, [given]);
  if (direct !== 'wrong' || !diagnoses) return direct;
  return verdictFor(caseData, diagnoses.synonymsOf(given));
}

/**
 * Whether the cards flipped include one of the case's deciding checks: the
 * cards that rule out what the rest of the workup leaves open.
 */
export function isConfirmed(caseData: Case, flipped: readonly string[]): boolean {
  const checks = caseData.workup?.decidingChecks ?? caseData.decidingChecks ?? [];
  return checks.some((check) => flipped.includes(check));
}

/** Points a flipped card costs in flip mode. */
export const FLIP_COST = 15;

/**
 * What the workup cost, in points: 15 a card in flip mode, the minutes of
 * every ordered item in pick mode (one point a minute).
 */
export function workupCost(caseData: Case, cards: readonly string[]): number {
  if (!caseData.workup) return FLIP_COST * cards.length;
  return cards.reduce((sum, id) => sum + (workupCatalog.get(id)?.minutes ?? 0), 0);
}

/**
 * [ordered] then [more], keeping only catalog items not already ordered and
 * stopping before the total would pass [budget] minutes.
 */
export function withinBudget(
  ordered: readonly string[],
  more: readonly string[],
  budget: number,
): string[] {
  const result = [...ordered];
  let spent = result.reduce((sum, id) => sum + (workupCatalog.get(id)?.minutes ?? 0), 0);
  for (const id of more) {
    const item = workupCatalog.get(id);
    if (!item || result.includes(id) || spent + item.minutes > budget) continue;
    result.push(id);
    spent += item.minutes;
  }
  return result;
}

/**
 * Score = max(0, 100 - C - 25W - 5N) + 10 if there were no wrong calls.
 * C is the workup's cost (`workupCost`: 15 a flipped card, or the minutes
 * ordered in pick mode), W wrong calls, N near misses. Transferred (3 wrong)
 * scores 0.
 *
 * A right call made before any deciding check was flipped is a lucky guess
 * (`confirmed` false): a quarter of the base score and no clean-call bonus.
 * A blind guess (25) then scores less than any right workup with no wrong
 * calls, even all five cards (35), and far less than flipping just the card
 * that settles it (95): the game rewards the check a clinician would order.
 */
export function score({
  cost,
  wrong,
  nearMisses,
  confirmed = true,
}: {
  cost: number;
  wrong: number;
  nearMisses: number;
  confirmed?: boolean;
}): number {
  if (wrong >= MAX_WRONG_CALLS) return 0;
  const base = Math.max(0, 100 - cost - 25 * wrong - 5 * nearMisses);
  if (!confirmed) return Math.round(base / 4);
  return base + (wrong === 0 ? 10 : 0);
}

export type ResultLabel =
  'Sharp call' | 'Solid workup' | 'Got there' | 'Lucky guess' | 'Transferred';

export const LUCKY_GUESS: ResultLabel = 'Lucky guess';

/**
 * The label for a finished case. A solved but unconfirmed call is always a
 * "Lucky guess", whatever it scored, so the debrief can say why.
 */
export function resultLabel(points: number, { luckyGuess = false } = {}): ResultLabel {
  if (luckyGuess) return LUCKY_GUESS;
  if (points >= 85) return 'Sharp call';
  if (points >= 55) return 'Solid workup';
  if (points >= 1) return 'Got there';
  return 'Transferred';
}
