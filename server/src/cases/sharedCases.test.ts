import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { FileCaseStore, readCaseFiles } from './caseStore.js';
import { stampOfSpecialty } from '../plays/locker.js';
import { normalizeAnswer } from './scoring.js';

const casesDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../shared/cases',
);

describe('shared/cases', () => {
  it('every case file passes the schema', async () => {
    // Throws with the file name and the problem if any case is invalid.
    await expect(readCaseFiles(casesDir)).resolves.not.toHaveLength(0);
    await expect(FileCaseStore.load(casesDir)).resolves.toBeInstanceOf(FileCaseStore);
  });

  it('no answer is both accepted and a near miss', async () => {
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      const accepted = new Set(caseData.answers.accepted.map(normalizeAnswer));
      const overlap = caseData.answers.nearMiss.filter((near) =>
        accepted.has(normalizeAnswer(near)),
      );
      expect(overlap, file).toEqual([]);
    }
  });

  it('every specialty has a stamp on the stamp card', async () => {
    // Add a new specialty to stampOfSpecialty in plays/locker.ts.
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      expect(Object.keys(stampOfSpecialty), file).toContain(caseData.specialty.toLowerCase());
    }
  });

  it('the canonical diagnosis is an accepted answer', async () => {
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      const accepted = caseData.answers.accepted.map(normalizeAnswer);
      expect(accepted, file).toContain(normalizeAnswer(caseData.diagnosis));
    }
  });

  it('the patient sprite matches the patient sex', async () => {
    const looksBySex = {
      female: [
        'older_woman',
        'young_woman',
        'woman_bob',
        'older_woman_glasses',
        'woman_curly',
        'woman_hijab',
        'woman_ponytail',
      ],
      male: [
        'older_man',
        'man_dark_hair',
        'man_beard',
        'man_glasses',
        'older_man_bald',
        'young_man_curly',
      ],
    };
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      if (!caseData.patientLook) continue;
      expect(looksBySex[caseData.patient.sex], file).toContain(caseData.patientLook);
    }
  });
});
