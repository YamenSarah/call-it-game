import type { DiagnosisList } from '../diagnoses/diagnosisList.js';
import type { Case } from './caseSchema.js';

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
 * Score = max(0, 100 - 15F - 25W - 5N) + 10 if there were no wrong calls.
 * F cards flipped, W wrong calls, N near misses. Transferred (3 wrong) scores 0.
 */
export function score({
  flipped,
  wrong,
  nearMisses,
}: {
  flipped: number;
  wrong: number;
  nearMisses: number;
}): number {
  if (wrong >= MAX_WRONG_CALLS) return 0;
  const base = Math.max(0, 100 - 15 * flipped - 25 * wrong - 5 * nearMisses);
  return base + (wrong === 0 ? 10 : 0);
}

export type ResultLabel = 'Sharp call' | 'Solid workup' | 'Got there' | 'Transferred';

export function resultLabel(points: number): ResultLabel {
  if (points >= 85) return 'Sharp call';
  if (points >= 55) return 'Solid workup';
  if (points >= 1) return 'Got there';
  return 'Transferred';
}
