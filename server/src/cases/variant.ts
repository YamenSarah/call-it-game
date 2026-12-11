import type { Case } from './caseSchema.js';
import { workupCatalog } from './workupCatalog.js';

/**
 * Case variants (GDD, "Case variants"). Zebra Friday: a rare diagnosis on a
 * Friday, with only 3 tokens and the score multiplied by 1.5. Every other
 * day is the plain daily case. Pure: the same case and date always give the
 * same variant, so a play's rules never change halfway through.
 */
export type VariantId = 'daily' | 'zebraFriday';

export interface Variant {
  id: VariantId;
  /** Workup cards the player may flip. */
  tokens: number;
  /** Pick mode: minutes the workup may take. */
  budget: number;
  /** Applied to the score; the result label still comes from the raw score. */
  multiplier: number;
}

export const ZEBRA_FRIDAY_TOKENS = 3;
export const ZEBRA_FRIDAY_MULTIPLIER = 1.5;
/** Zebra Friday's workup minutes in pick mode, in step with its 3 tokens. */
export const ZEBRA_FRIDAY_BUDGET = 40;

/** Whether YYYY-MM-DD is a Friday. False for anything that isn't a date. */
export function isFriday(date: string): boolean {
  const time = Date.parse(`${date}T00:00:00Z`);
  return !Number.isNaN(time) && new Date(time).getUTCDay() === 5;
}

export function variantOf(caseData: Case, date: string): Variant {
  const budget = caseData.workup?.budget ?? workupCatalog.budgetMinutes;
  if (caseData.difficulty === 'zebra' && isFriday(date)) {
    return {
      id: 'zebraFriday',
      tokens: Math.min(caseData.tokens, ZEBRA_FRIDAY_TOKENS),
      budget: Math.min(budget, ZEBRA_FRIDAY_BUDGET),
      multiplier: ZEBRA_FRIDAY_MULTIPLIER,
    };
  }
  return { id: 'daily', tokens: caseData.tokens, budget, multiplier: 1 };
}
