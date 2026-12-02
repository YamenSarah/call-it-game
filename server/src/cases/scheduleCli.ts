import { readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { calendarDate } from './caseSchema.js';
import { readCaseFiles } from './caseStore.js';
import { planSchedule } from './schedule.js';

/**
 * Schedules every approved, undated case onto the next free days.
 *   npm run cases:schedule -- 2026-12-10          # preview
 *   npm run cases:schedule -- 2026-12-10 --write  # set status and scheduledFor
 */
const here = path.dirname(fileURLToPath(import.meta.url));
const casesDir = process.env.CASES_DIR ?? path.resolve(here, '../../../shared/cases');

const args = process.argv.slice(2);
const from = calendarDate.safeParse(args.find((arg) => !arg.startsWith('--')));
if (!from.success) {
  console.error('Usage: npm run cases:schedule -- YYYY-MM-DD [--write]');
  process.exit(1);
}
const write = args.includes('--write');

const files = await readCaseFiles(casesDir);
const plan = planSchedule(
  files.map(({ caseData }) => caseData),
  from.data,
);
if (plan.length === 0) console.log('No approved cases without a date.');

for (const { id, date } of plan) {
  console.log(`${date}  ${id}`);
  if (!write) continue;
  const file = path.join(casesDir, `${id}.json`);
  const raw = JSON.parse(await readFile(file, 'utf8')) as Record<string, unknown>;
  raw.status = 'scheduled';
  raw.scheduledFor = date;
  await writeFile(file, `${JSON.stringify(raw, null, 2)}\n`);
}
if (plan.length > 0 && !write) console.log('Preview only. Add --write to save.');
