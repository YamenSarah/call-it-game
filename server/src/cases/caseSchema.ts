import { z } from 'zod';

/**
 * One case, as authored and signed. The JSON files in shared/cases/ follow this
 * shape (see the case-authoring skill). The device only ever sees
 * `toCaseView()`, never the answers.
 */
export const cardTypes = ['history', 'exam', 'labs', 'imaging', 'test'] as const;
export type CardType = (typeof cardTypes)[number];

export const workupCardSchema = z.object({
  type: z.enum(cardTypes),
  /** Two-word reminder printed on the card face. */
  label: z.string().min(1).max(24),
  finding: z.string().min(1),
  /** The exact words in `finding` to highlight as the key clue. */
  keyClue: z.string().min(1),
});

export const caseSchema = z
  .object({
    id: z.string().regex(/^[a-z0-9-]+$/),
    version: z.number().int().positive(),
    status: z.enum(['draft', 'in_review', 'approved', 'scheduled', 'live', 'flagged', 'retired']),
    specialty: z.string(),
    difficulty: z.enum(['horse', 'zebra']),
    patient: z.object({ age: z.number().int().min(0), sex: z.enum(['male', 'female']) }),
    chiefComplaint: z.string().min(1),
    vitals: z.record(z.string(), z.string()),
    tokens: z.number().int().positive().default(5),
    cards: z.array(workupCardSchema).length(5),
    answers: z.object({
      accepted: z.array(z.string().min(1)).min(1),
      nearMiss: z.array(z.string().min(1)).default([]),
    }),
    diagnosis: z.string().min(1),
    pearl: z.string().min(1),
    author: z.string().min(1),
    reviewers: z.array(z.string()),
    sources: z.array(z.string()).min(1),
  })
  .superRefine((value, ctx) => {
    const types = new Set(value.cards.map((card) => card.type));
    if (types.size !== cardTypes.length) {
      ctx.addIssue({ code: 'custom', message: 'cards must cover each card type once' });
    }
    value.cards.forEach((card, index) => {
      if (!card.finding.includes(card.keyClue)) {
        ctx.addIssue({
          code: 'custom',
          path: ['cards', index, 'keyClue'],
          message: 'keyClue must be words from finding',
        });
      }
    });
  });

export type Case = z.infer<typeof caseSchema>;

/** What the device receives: no answers, diagnosis, pearl or key clues. */
export interface CaseView {
  id: string;
  playId: string;
  chiefComplaint: string;
  vitals: Record<string, string>;
  tokens: number;
  cards: { type: CardType; label: string; finding: string }[];
}

export function toCaseView(caseData: Case, playId: string): CaseView {
  return {
    id: caseData.id,
    playId,
    chiefComplaint: caseData.chiefComplaint,
    vitals: caseData.vitals,
    tokens: caseData.tokens,
    cards: caseData.cards.map(({ type, label, finding }) => ({ type, label, finding })),
  };
}
