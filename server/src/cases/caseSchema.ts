import { z } from 'zod';
import { variantOf, type VariantId } from './variant.js';
import { cardTypes, type CardType, type MenuItem, workupCatalog } from './workupCatalog.js';

export { cardTypes, type CardType };

/**
 * One case, as authored and signed. The JSON files in shared/cases/ follow this
 * shape (see the case-authoring skill). The device only ever sees
 * `toCaseView()`, never the answers.
 */
export const workupCardSchema = z.object({
  type: z.enum(cardTypes),
  /** Two-word reminder printed on the card face. */
  label: z.string().min(1).max(24),
  finding: z.string().min(1),
  /** The exact words in `finding` to highlight as the key clue. */
  keyClue: z.string().min(1),
});

/**
 * A pick-mode workup: the player orders items from the shared catalog
 * (shared/workup/catalog.json) card by card, and each costs minutes. The case
 * writes only the results that differ from the catalog's normal ones.
 */
export const workupSchema = z.object({
  /** Minutes for the workup; the catalog's `budgetMinutes` when absent. */
  budget: z.number().int().positive().optional(),
  /** Item id -> this patient's result. Anything not listed reads normal. */
  results: z.record(z.string(), z.string().min(1)),
  /** Items a clinician would order here; the debrief marks the rest as not needed. */
  helpful: z.array(z.string()).min(1),
  /**
   * Items that settle the diagnosis, any one of which confirms a call. A
   * right call before any of them is ordered is a lucky guess. Never sent
   * to the device before the case is over.
   */
  decidingChecks: z.array(z.string()).min(1),
  /**
   * What else it could be, and the items that rule each one out. The
   * debrief names the ones the player's workup left open.
   */
  differentials: z
    .array(z.object({ name: z.string().min(1), ruledOutBy: z.array(z.string()).min(1) }))
    .default([]),
});

export type Workup = z.infer<typeof workupSchema>;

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
    /** Flip mode: five cards, one per type. A case has either `cards` or `workup`. */
    cards: z.array(workupCardSchema).length(5).optional(),
    /** Pick mode: orders from the shared catalog. */
    workup: workupSchema.optional(),
    /**
     * The cards that settle the diagnosis: each one, on its own, rules out
     * the differentials the earlier cards still leave open. A correct call
     * made before any of them is flipped is a lucky guess and scores half
     * (scoring.ts). Never sent to the device before the case is over.
     */
    decidingChecks: z.array(z.enum(cardTypes)).min(1).optional(),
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
    if (value.workup) {
      if (value.cards || value.decidingChecks) {
        ctx.addIssue({
          code: 'custom',
          message: 'a pick-mode case (workup) has no cards or top-level decidingChecks',
        });
      }
      checkWorkup(value.workup, ctx);
      return;
    }
    if (!value.cards || !value.decidingChecks) {
      ctx.addIssue({
        code: 'custom',
        message: 'a case needs cards and decidingChecks, or a workup',
      });
      return;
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

function checkWorkup(workup: Workup, ctx: z.RefinementCtx): void {
  const known = (id: string, path: (string | number)[]) => {
    if (!workupCatalog.has(id)) {
      ctx.addIssue({
        code: 'custom',
        path: ['workup', ...path],
        message: `unknown workup item ${id}`,
      });
    }
  };
  for (const id of Object.keys(workup.results)) known(id, ['results', id]);
  workup.helpful.forEach((id, index) => {
    known(id, ['helpful', index]);
  });
  workup.decidingChecks.forEach((id, index) => {
    known(id, ['decidingChecks', index]);
  });
  workup.differentials.forEach((differential, index) => {
    differential.ruledOutBy.forEach((id, at) => {
      known(id, ['differentials', index, 'ruledOutBy', at]);
    });
  });
  for (const id of workupCatalog.required) {
    if (!(id in workup.results)) {
      ctx.addIssue({
        code: 'custom',
        path: ['workup', 'results'],
        message: `every workup writes its own ${id}`,
      });
    }
  }
  for (const id of workup.decidingChecks) {
    if (!workup.helpful.includes(id)) {
      ctx.addIssue({
        code: 'custom',
        path: ['workup', 'helpful'],
        message: `deciding check ${id} must be helpful too`,
      });
    }
  }
  // An item that rules out a differential is never "not needed".
  for (const differential of workup.differentials) {
    for (const id of differential.ruledOutBy) {
      if (!workup.helpful.includes(id)) {
        ctx.addIssue({
          code: 'custom',
          path: ['workup', 'helpful'],
          message: `${id} rules out ${differential.name}, so it must be helpful too`,
        });
      }
    }
  }
}

export type Case = z.infer<typeof caseSchema>;

/** Which way a case plays: flip a card per type, or order items from the catalog. */
export type CaseMode = 'flip' | 'pick';

export function modeOf(caseData: Case): CaseMode {
  return caseData.workup ? 'pick' : 'flip';
}

/** Card faces in pick mode, where every case shows the same five. */
export const pickCardLabels: Record<CardType, string> = {
  history: 'History',
  exam: 'Exam',
  labs: 'Labs',
  imaging: 'Imaging',
  test: 'Tests',
};

/** What an ordered item returned, as the device sees it. */
export interface OrderResult {
  item: string;
  card: CardType;
  label: string;
  minutes: number;
  result: string;
}

/** The result of [id] for this case's patient: the case's own, or the catalog's normal. */
export function orderResult(caseData: Case, id: string): OrderResult {
  const item = workupCatalog.get(id);
  if (!item) throw new Error(`Unknown workup item ${id}`);
  return {
    item: id,
    card: item.card,
    label: item.label,
    minutes: item.minutes,
    result: caseData.workup?.results[id] ?? workupCatalog.normalFor(id, caseData.patient.sex),
  };
}

/** What the device receives: no answers, diagnosis, pearl, key clues or deciding checks. */
export interface CaseView {
  id: string;
  playId: string;
  chiefComplaint: string;
  patient?: (typeof patientLooks)[number];
  symptoms: (typeof symptomIcons)[number][];
  vitals: Record<string, string>;
  /** Flip mode: cards the player may flip. */
  tokens: number;
  /** "zebraFriday" on a Friday zebra; "daily" otherwise. */
  variant: VariantId;
  mode: CaseMode;
  /** Pick mode: minutes the workup may take. */
  budget?: number;
  /** Flip mode sends each card's finding; pick mode only the five card faces. */
  cards: { type: CardType; label: string; finding?: string }[];
  /** Pick mode: everything that can be ordered, the same for every case. */
  menu?: MenuItem[];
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
    ...(caseData.workup
      ? {
          mode: 'pick' as const,
          budget: variant.budget,
          // An empty finding keeps clients from before pick mode loading.
          cards: cardTypes.map((type) => ({ type, label: pickCardLabels[type], finding: '' })),
          menu: workupCatalog.menu(),
        }
      : {
          mode: 'flip' as const,
          cards: (caseData.cards ?? []).map(({ type, label, finding }) => ({
            type,
            label,
            finding,
          })),
        }),
  };
}
