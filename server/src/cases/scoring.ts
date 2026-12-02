import type { Case } from './caseSchema.js';

/**
 * Pure game rules from the GDD ("Case structure and scoring rules").
 * Keep this file free of I/O so it stays trivially testable.
 */

export type Verdict = 'correct' | 'nearMiss' | 'wrong';

export const MAX_WRONG_CALLS = 3;

/** Lower-case, drop punctuation and extra spaces, so "Inferior STEMI." matches. */
export function normalizeAnswer(answer: string): string {
  return answer
    .toLowerCase()
    .normalize('NFKD')
    .replace(/[^\p{L}\p{N}\s]/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

export function judgeAnswer(caseData: Case, answer: string): Verdict {
  const given = normalizeAnswer(answer);
  if (caseData.answers.accepted.some((accepted) => normalizeAnswer(accepted) === given)) {
    return 'correct';
  }
  if (caseData.answers.nearMiss.some((near) => normalizeAnswer(near) === given)) {
    return 'nearMiss';
  }
  return 'wrong';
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
