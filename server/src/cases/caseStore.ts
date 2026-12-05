import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { type Case, caseSchema, servedStatuses } from './caseSchema.js';
import { isFriday } from './variant.js';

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

export interface CaseFile {
  file: string;
  caseData: Case;
}

/**
 * Reads and validates every case file in [dir], whatever its status. Throws
 * with the file name on a bad file, an id that doesn't match its file name, or
 * two served cases scheduled for the same day.
 */
export async function readCaseFiles(dir: string): Promise<CaseFile[]> {
  const files = (await readdir(dir)).filter((file) => file.endsWith('.json')).sort();
  const result: CaseFile[] = [];
  for (const file of files) {
    const raw: unknown = JSON.parse(await readFile(path.join(dir, file), 'utf8'));
    const parsed = caseSchema.safeParse(raw);
    if (!parsed.success) {
      throw new Error(`${file}: ${parsed.error.message}`);
    }
    if (`${parsed.data.id}.json` !== file) {
      throw new Error(`${file}: id "${parsed.data.id}" must match the file name`);
    }
    result.push({ file, caseData: parsed.data });
  }
  const days = new Map<string, string>();
  for (const { file, caseData } of result) {
    if (!isServed(caseData) || !caseData.scheduledFor) continue;
    const other = days.get(caseData.scheduledFor);
    if (other) {
      throw new Error(`${file}: ${caseData.scheduledFor} is already taken by ${other}`);
    }
    days.set(caseData.scheduledFor, file);
  }
  return result;
}

export function isServed(caseData: Case): boolean {
  return (servedStatuses as readonly string[]).includes(caseData.status);
}

export class FileCaseStore implements CaseStore {
  private readonly byDate: Map<string, Case>;
  /** Served cases without a date, rotated through on days nothing is scheduled. */
  private readonly rotation: Case[];
  private readonly zebras: Case[];

  private constructor(private readonly cases: Case[]) {
    this.byDate = new Map(
      cases.flatMap((caseData) =>
        caseData.scheduledFor ? [[caseData.scheduledFor, caseData] as const] : [],
      ),
    );
    const unscheduled = cases.filter((caseData) => !caseData.scheduledFor);
    const pool = unscheduled.length > 0 ? unscheduled : cases;
    // Six horses for every zebra: zebras wait for Friday, unless there is
    // nothing else to serve.
    const horses = pool.filter((caseData) => caseData.difficulty !== 'zebra');
    this.rotation = horses.length > 0 ? horses : pool;
    this.zebras = pool.filter((caseData) => caseData.difficulty === 'zebra');
  }

  /** Loads every served case in [dir]. Throws on a bad file or an empty bank. */
  static async load(dir: string): Promise<FileCaseStore> {
    const cases = (await readCaseFiles(dir))
      .map(({ caseData }) => caseData)
      .filter((caseData) => isServed(caseData));
    if (cases.length === 0) throw new Error(`No playable cases in ${dir}`);
    return new FileCaseStore(cases);
  }

  /** For tests: a store over cases already in memory, served ones only. */
  static fromCases(cases: Case[]): FileCaseStore {
    const served = cases.filter((caseData) => isServed(caseData));
    if (served.length === 0) throw new Error('No playable cases');
    return new FileCaseStore(served);
  }

  get(id: string): Promise<Case | undefined> {
    return Promise.resolve(this.cases.find((caseData) => caseData.id === id));
  }

  /**
   * The case scheduled for [date], or else one from the rotation of served
   * cases without a date, picked by day number so every player gets the same one.
   * Undated zebras only come up on Fridays (Zebra Friday).
   */
  forDate(date: string): Promise<Case> {
    const scheduled = this.byDate.get(date);
    if (scheduled) return Promise.resolve(scheduled);
    const day = Math.floor(Date.parse(`${date}T00:00:00Z`) / 86_400_000);
    // Zebra Friday: a zebra each Friday, a different one each week.
    const friday = isFriday(date) && this.zebras.length > 0;
    const rotation = friday ? this.zebras : this.rotation;
    const index = friday ? Math.floor(day / 7) : day;
    const count = rotation.length;
    const picked = rotation[((index % count) + count) % count];
    if (!picked) throw new Error('empty case store');
    return Promise.resolve(picked);
  }
}
