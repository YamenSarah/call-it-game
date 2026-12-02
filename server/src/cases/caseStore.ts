import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { type Case, caseSchema } from './caseSchema.js';

/**
 * Where cases come from. The file store reads shared/cases/*.json and is enough
 * for development and the first deploy; a Postgres store replaces it behind the
 * same interface.
 */
export interface CaseStore {
  get(id: string): Promise<Case | undefined>;
  /** The case for a calendar day (YYYY-MM-DD, the player's local date). */
  forDate(date: string): Promise<Case>;
}

export class FileCaseStore implements CaseStore {
  private cases: Case[] = [];

  private constructor(cases: Case[]) {
    this.cases = cases;
  }

  /** Loads and validates every approved case in [dir]. Throws on a bad file. */
  static async load(dir: string): Promise<FileCaseStore> {
    const files = (await readdir(dir)).filter((file) => file.endsWith('.json')).sort();
    const cases: Case[] = [];
    for (const file of files) {
      const raw: unknown = JSON.parse(await readFile(path.join(dir, file), 'utf8'));
      const parsed = caseSchema.safeParse(raw);
      if (!parsed.success) {
        throw new Error(`${file}: ${parsed.error.message}`);
      }
      if (['approved', 'scheduled', 'live'].includes(parsed.data.status)) {
        cases.push(parsed.data);
      }
    }
    if (cases.length === 0) throw new Error(`No playable cases in ${dir}`);
    return new FileCaseStore(cases);
  }

  get(id: string): Promise<Case | undefined> {
    return Promise.resolve(this.cases.find((caseData) => caseData.id === id));
  }

  /** Rotates through the bank by day number until scheduling exists. */
  forDate(date: string): Promise<Case> {
    const day = Math.floor(Date.parse(`${date}T00:00:00Z`) / 86_400_000);
    const index = ((day % this.cases.length) + this.cases.length) % this.cases.length;
    const picked = this.cases[index];
    if (!picked) throw new Error('empty case store');
    return Promise.resolve(picked);
  }
}
