import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { z } from 'zod';
import { normalizeAnswer } from '../cases/scoring.js';

/**
 * The diagnosis vocabulary behind the call box's autocomplete
 * (shared/diagnoses/diagnoses.json). It is one fixed list for every player
 * and every day, never filtered by a case, so it says nothing about today's
 * answer. The server also uses it to read a typed synonym as its entry, so
 * "Wegener's granulomatosis" is judged like "granulomatosis with polyangiitis".
 */
export const diagnosisFileSchema = z.object({
  version: z.number().int().positive(),
  diagnoses: z
    .array(
      z.object({
        name: z.string().trim().min(1).max(120),
        aliases: z.array(z.string().trim().min(1).max(120)).optional(),
      }),
    )
    .min(1),
});

export type DiagnosisFile = z.infer<typeof diagnosisFileSchema>;

export interface DiagnosisEntry {
  name: string;
  aliases: string[];
}

export class DiagnosisList {
  readonly version: number;
  readonly entries: readonly DiagnosisEntry[];
  /** Normalized name or alias -> every normalized term of its entry. */
  private readonly terms = new Map<string, readonly string[]>();

  /** Validates `file` (anything parsed from JSON) and indexes its terms. */
  constructor(file: unknown) {
    const parsed = diagnosisFileSchema.parse(file);
    this.version = parsed.version;
    this.entries = parsed.diagnoses.map(({ name, aliases }) => ({
      name,
      aliases: aliases ?? [],
    }));
    for (const entry of this.entries) {
      const keys = [entry.name, ...entry.aliases].map(normalizeAnswer);
      for (const key of keys) {
        if (this.terms.has(key)) {
          throw new Error(`diagnosis list: "${key}" appears twice (in "${entry.name}")`);
        }
        this.terms.set(key, keys);
      }
    }
  }

  /**
   * The normalized name and aliases of the entry that `normalized` names, or
   * an empty list when it names none.
   */
  synonymsOf(normalized: string): readonly string[] {
    return this.terms.get(normalized) ?? [];
  }

  /** What GET /api/diagnoses sends: the whole list, the same for everyone. */
  toJSON(): { version: number; diagnoses: DiagnosisEntry[] } {
    return { version: this.version, diagnoses: [...this.entries] };
  }
}

export function loadDiagnosisList(file: string): DiagnosisList {
  try {
    return new DiagnosisList(JSON.parse(readFileSync(file, 'utf8')));
  } catch (error) {
    throw new Error(`${file}: ${error instanceof Error ? error.message : String(error)}`, {
      cause: error,
    });
  }
}

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');

/** shared/diagnoses/diagnoses.json. Override with DIAGNOSES_FILE. */
export const diagnosesFile =
  process.env.DIAGNOSES_FILE ?? path.join(repoRoot, 'shared/diagnoses/diagnoses.json');

/** Loaded once at startup; a broken file stops the server from booting. */
export const diagnoses = loadDiagnosisList(diagnosesFile);
