import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { z } from 'zod';

/**
 * The workup catalog (shared/workup/catalog.json): every question, exam,
 * lab, scan and bedside test a player can order in a pick-mode case, with
 * what it costs in minutes and its normal result. It is one fixed menu for
 * every case and every player, so the menu says nothing about today's
 * answer. A case writes only the results that differ from normal
 * (`workup.results` in caseSchema.ts).
 */

/** The five workup cards, in the order the hand shows them. */
export const cardTypes = ['history', 'exam', 'labs', 'imaging', 'test'] as const;
export type CardType = (typeof cardTypes)[number];

const normalSchema = z.union([
  z.string().min(1),
  z.object({ male: z.string().min(1), female: z.string().min(1) }),
]);

export const catalogFileSchema = z.object({
  version: z.number().int().positive(),
  /** Minutes a case gives for the workup unless it sets its own. */
  budgetMinutes: z.number().int().positive(),
  items: z
    .array(
      z.object({
        /** `<card>.<name>`, for example `labs.cbc`. */
        id: z.string().regex(/^[a-z]+\.[a-z0-9_]+$/),
        card: z.enum(cardTypes),
        /** What the menu shows; short enough for a phone. */
        label: z.string().min(1).max(24),
        minutes: z.number().int().positive(),
        /** Every pick-mode case must write its own result for this item. */
        required: z.boolean().default(false),
        normal: normalSchema,
      }),
    )
    .min(1),
});

export type CatalogItem = z.infer<typeof catalogFileSchema>['items'][number];
export type Sex = 'male' | 'female';

/** One item as the device sees it: no results. */
export interface MenuItem {
  id: string;
  card: CardType;
  label: string;
  minutes: number;
}

export class WorkupCatalog {
  readonly version: number;
  readonly budgetMinutes: number;
  readonly items: readonly CatalogItem[];
  private readonly byId = new Map<string, CatalogItem>();

  constructor(file: unknown) {
    const parsed = catalogFileSchema.parse(file);
    this.version = parsed.version;
    this.budgetMinutes = parsed.budgetMinutes;
    this.items = parsed.items;
    for (const item of parsed.items) {
      if (this.byId.has(item.id)) throw new Error(`workup catalog: "${item.id}" appears twice`);
      if (!item.id.startsWith(`${item.card}.`)) {
        throw new Error(`workup catalog: "${item.id}" must start with "${item.card}."`);
      }
      this.byId.set(item.id, item);
    }
  }

  get(id: string): CatalogItem | undefined {
    return this.byId.get(id);
  }

  has(id: string): boolean {
    return this.byId.has(id);
  }

  /** Items every pick-mode case must give its own result for. */
  get required(): string[] {
    return this.items.filter((item) => item.required).map((item) => item.id);
  }

  /** The item's normal result for a patient of [sex]. */
  normalFor(id: string, sex: Sex): string {
    const item = this.byId.get(id);
    if (!item) throw new Error(`Unknown workup item ${id}`);
    return typeof item.normal === 'string' ? item.normal : item.normal[sex];
  }

  /** The menu the device shows: the same for every case. */
  menu(): MenuItem[] {
    return this.items.map(({ id, card, label, minutes }) => ({ id, card, label, minutes }));
  }
}

export function loadWorkupCatalog(file: string): WorkupCatalog {
  try {
    return new WorkupCatalog(JSON.parse(readFileSync(file, 'utf8')));
  } catch (error) {
    throw new Error(`${file}: ${error instanceof Error ? error.message : String(error)}`, {
      cause: error,
    });
  }
}

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');

/** shared/workup/catalog.json. Override with WORKUP_CATALOG_FILE. */
export const workupCatalogFile =
  process.env.WORKUP_CATALOG_FILE ?? path.join(repoRoot, 'shared/workup/catalog.json');

/** Loaded once at startup; a broken file stops the server from booting. */
export const workupCatalog = loadWorkupCatalog(workupCatalogFile);
