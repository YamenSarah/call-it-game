import { mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { describe, expect, it } from 'vitest';
import { type Case, caseSchema } from './caseSchema.js';
import { FileCaseStore, readCaseFiles } from './caseStore.js';
import { planSchedule } from './schedule.js';

function makeCase(overrides: Partial<Case> & { id: string }): Case {
  return caseSchema.parse({
    version: 1,
    status: 'approved',
    specialty: 'test',
    difficulty: 'horse',
    patient: { age: 40, sex: 'female' },
    chiefComplaint: 'A test patient',
    vitals: { HR: '80' },
    cards: ['history', 'exam', 'labs', 'imaging', 'test'].map((type) => ({
      type,
      label: type,
      finding: `the ${type} clue`,
      keyClue: 'clue',
    })),
    decidingChecks: ['test'],
    answers: { accepted: ['answer'] },
    diagnosis: 'Answer',
    pearl: 'A pearl.',
    author: 'Test',
    reviewers: [],
    sources: ['A source'],
    ...overrides,
  });
}

describe('caseSchema scheduling', () => {
  it('requires a date once a case is scheduled', () => {
    expect(() => makeCase({ id: 'a', status: 'scheduled' })).toThrow(/scheduledFor/);
  });

  it('rejects a patient look or symptom the app does not ship', () => {
    expect(() => caseSchema.parse({ ...makeCase({ id: 'a' }), patientLook: 'robot' })).toThrow();
    expect(() => caseSchema.parse({ ...makeCase({ id: 'a' }), symptoms: ['elbow'] })).toThrow();
  });

  it('rejects a date that is not on the calendar', () => {
    expect(() => makeCase({ id: 'a', scheduledFor: '2026-02-30' })).toThrow(/calendar date/);
  });
});

describe('FileCaseStore.forDate', () => {
  const pinned = makeCase({ id: 'pinned', status: 'scheduled', scheduledFor: '2026-12-10' });
  const loose = makeCase({ id: 'loose' });
  const other = makeCase({ id: 'other' });
  const hidden = makeCase({ id: 'hidden', status: 'in_review', scheduledFor: '2026-12-11' });
  const store = FileCaseStore.fromCases([pinned, loose, other, hidden]);

  it('serves the case scheduled for that day', async () => {
    await expect(store.forDate('2026-12-10')).resolves.toMatchObject({ id: 'pinned' });
  });

  it('rotates through undated served cases on other days', async () => {
    const ids = new Set<string>();
    for (const date of ['2026-12-11', '2026-12-12', '2026-12-13', '2026-12-14']) {
      ids.add((await store.forDate(date)).id);
    }
    expect([...ids].sort()).toEqual(['loose', 'other']);
  });

  it('never serves a case that is not approved, scheduled or live', async () => {
    await expect(store.get('hidden')).resolves.toBeUndefined();
  });

  it('saves zebras for Fridays, a different one each week', async () => {
    const zebraStore = FileCaseStore.fromCases([
      loose,
      other,
      makeCase({ id: 'zebra-a', difficulty: 'zebra' }),
      makeCase({ id: 'zebra-b', difficulty: 'zebra' }),
    ]);
    // Fridays Dec 4 and Dec 11, 2026.
    const fridays = [
      (await zebraStore.forDate('2026-12-04')).id,
      (await zebraStore.forDate('2026-12-11')).id,
    ];
    expect(fridays.sort()).toEqual(['zebra-a', 'zebra-b']);
    for (const date of ['2026-12-05', '2026-12-06', '2026-12-07', '2026-12-08']) {
      expect((await zebraStore.forDate(date)).difficulty, date).toBe('horse');
    }
  });

  it('falls back to every served case when all of them have dates', async () => {
    const only = FileCaseStore.fromCases([pinned]);
    await expect(only.forDate('2027-01-01')).resolves.toMatchObject({ id: 'pinned' });
  });
});

describe('readCaseFiles', () => {
  async function dirWith(cases: Case[]): Promise<string> {
    const dir = await mkdtemp(path.join(tmpdir(), 'cases-'));
    for (const caseData of cases) {
      await writeFile(path.join(dir, `${caseData.id}.json`), JSON.stringify(caseData));
    }
    return dir;
  }

  it('rejects two served cases on the same day', async () => {
    const dir = await dirWith([
      makeCase({ id: 'one', status: 'scheduled', scheduledFor: '2026-12-10' }),
      makeCase({ id: 'two', status: 'scheduled', scheduledFor: '2026-12-10' }),
    ]);
    await expect(readCaseFiles(dir)).rejects.toThrow(/already taken by one\.json/);
  });

  it('rejects an id that does not match the file name', async () => {
    const dir = await dirWith([]);
    await writeFile(path.join(dir, 'wrong-name.json'), JSON.stringify(makeCase({ id: 'right' })));
    await expect(readCaseFiles(dir)).rejects.toThrow(/must match the file name/);
  });
});

describe('planSchedule', () => {
  it('gives approved undated cases the next free days, skipping taken ones', () => {
    const plan = planSchedule(
      [
        makeCase({ id: 'a' }),
        makeCase({ id: 'taken', status: 'scheduled', scheduledFor: '2026-12-11' }),
        makeCase({ id: 'draft', status: 'in_review' }),
        makeCase({ id: 'b' }),
        makeCase({ id: 'c' }),
      ],
      '2026-12-10',
    );
    expect(plan).toEqual([
      { id: 'a', date: '2026-12-10' },
      { id: 'b', date: '2026-12-12' },
      { id: 'c', date: '2026-12-13' },
    ]);
  });

  it('crosses month and year ends', () => {
    const plan = planSchedule([makeCase({ id: 'a' }), makeCase({ id: 'b' })], '2026-12-31');
    expect(plan.map(({ date }) => date)).toEqual(['2026-12-31', '2027-01-01']);
  });
});
