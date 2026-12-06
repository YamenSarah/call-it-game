import { z } from 'zod';
import { variantOf, type VariantId } from './variant.js';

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

/** A calendar day, YYYY-MM-DD, that exists (no 2026-02-30). */
export const calendarDate = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/)
  .refine((value) => {
    const time = Date.parse(`${value}T00:00:00Z`);
    return !Number.isNaN(time) && new Date(time).toISOString().startsWith(value);
  }, 'not a real calendar date');

/** Statuses the server serves to players. Everything else stays in the repo only. */
export const servedStatuses = ['approved', 'scheduled', 'live'] as const;

/** Bedside patient sprites the app ships (docs/art.md, `PatientLook`). */
export const patientLooks = [
  'older_woman',
  'man_dark_hair',
  'young_woman',
  'older_man',
  'woman_bob',
  'man_beard',
  'man_glasses',
  'older_man_bald',
  'older_woman_glasses',
  'woman_curly',
  'woman_hijab',
  'woman_ponytail',
  'young_man_curly',
] as const;

/** Symptom bubble icons the app ships (docs/art.md, `SymptomIcon`). */
export const symptomIcons = [
  'heart',
  'lungs',
  'stomach',
  'fever',
  'brain',
  'headache',
  'blood',
  'bone',
  'eye',
  'kidney',
  'dizzy',
  'rash',
  'throat',
  'pill',
] as const;

export const caseSchema = z
  .object({
    id: z.string().regex(/^[a-z0-9-]+$/),
    version: z.number().int().positive(),
    status: z.enum(['draft', 'in_review', 'approved', 'scheduled', 'live', 'flagged', 'retired']),
    specialty: z.string(),
    difficulty: z.enum(['horse', 'zebra']),
    patient: z.object({ age: z.number().int().min(0), sex: z.enum(['male', 'female']) }),
    chiefComplaint: z.string().min(1),
    /** Which bedside sprite to show; sent as `patient`. Optional: the app picks one from age and sex. */
    patientLook: z.enum(patientLooks).optional(),
    /** Icon bubbles over the patient. Show the presenting complaint, never the answer. */
    symptoms: z.array(z.enum(symptomIcons)).max(3).default([]),
    vitals: z.record(z.string(), z.string()),
    tokens: z.number().int().positive().default(5),
    cards: z.array(workupCardSchema).length(5),
    /**
     * The cards that settle the diagnosis: each one, on its own, rules out
     * the differentials the earlier cards still leave open. A correct call
     * made before any of them is flipped is a lucky guess and scores half
     * (scoring.ts). Never sent to the device before the case is over.
     */
    decidingChecks: z.array(z.enum(cardTypes)).min(1),
    answers: z.object({
      accepted: z.array(z.string().min(1)).min(1),
      nearMiss: z.array(z.string().min(1)).default([]),
    }),
    diagnosis: z.string().min(1),
    pearl: z.string().min(1),
    author: z.string().min(1),
    reviewers: z.array(z.string()),
    sources: z.array(z.string()).min(1),
    /** The day this case is the daily case. Required once `status` is `scheduled`. */
    scheduledFor: calendarDate.optional(),
  })
  .superRefine((value, ctx) => {
    if (value.status === 'scheduled' && !value.scheduledFor) {
      ctx.addIssue({
        code: 'custom',
        path: ['scheduledFor'],
        message: 'a scheduled case needs scheduledFor',
      });
    }
    const types = new Set(value.cards.map((card) => card.type));
    if (types.size !== cardTypes.length) {
      ctx.addIssue({ code: 'custom', message: 'cards must cover each card type once' });
    }
    if (new Set(value.decidingChecks).size !== value.decidingChecks.length) {
      ctx.addIssue({
        code: 'custom',
        path: ['decidingChecks'],
        message: 'decidingChecks lists a card twice',
      });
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

/** What the device receives: no answers, diagnosis, pearl, key clues or deciding checks. */
export interface CaseView {
  id: string;
  playId: string;
  chiefComplaint: string;
  patient?: (typeof patientLooks)[number];
  symptoms: (typeof symptomIcons)[number][];
  vitals: Record<string, string>;
  tokens: number;
  /** "zebraFriday" on a Friday zebra; "daily" otherwise. */
  variant: VariantId;
  cards: { type: CardType; label: string; finding: string }[];
}

/** [date] is the play's date, which decides the variant (Zebra Friday). */
export function toCaseView(caseData: Case, playId: string, date: string): CaseView {
  const variant = variantOf(caseData, date);
  return {
    id: caseData.id,
    playId,
    chiefComplaint: caseData.chiefComplaint,
    ...(caseData.patientLook ? { patient: caseData.patientLook } : {}),
    symptoms: caseData.symptoms,
    vitals: caseData.vitals,
    tokens: variant.tokens,
    variant: variant.id,
    cards: caseData.cards.map(({ type, label, finding }) => ({ type, label, finding })),
  };
}
