import type { Case } from './caseSchema.js';

export interface Assignment {
  id: string;
  date: string;
}

/** [date] plus [days], as YYYY-MM-DD in UTC. */
export function addDays(date: string, days: number): string {
  return new Date(Date.parse(`${date}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
}

/**
 * Gives each `approved` case without a date the next free day from [from]
 * onwards, in the order given. Days already taken by any case are skipped.
 * Pure, so the CLI and tests share it.
 */
export function planSchedule(cases: readonly Case[], from: string): Assignment[] {
  const taken = new Set(cases.flatMap((caseData) => caseData.scheduledFor ?? []));
  const assignments: Assignment[] = [];
  let day = from;
  for (const caseData of cases) {
    if (caseData.status !== 'approved' || caseData.scheduledFor) continue;
    while (taken.has(day)) day = addDays(day, 1);
    assignments.push({ id: caseData.id, date: day });
    taken.add(day);
  }
  return assignments;
}
