import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { type Case, caseSchema } from '../cases/caseSchema.js';
import { readCaseFiles } from '../cases/caseStore.js';
import { judgeAnswer, normalizeAnswer } from '../cases/scoring.js';
import { DiagnosisList, diagnoses } from './diagnosisList.js';

const casesDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../shared/cases',
);

function makeCase(answers: { accepted: string[]; nearMiss?: string[] }): Case {
  return caseSchema.parse({
    id: 'test',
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
    answers,
    diagnosis: answers.accepted[0],
    pearl: 'A pearl.',
    author: 'Test',
    reviewers: [],
    sources: ['A source'],
  });
}

const list = new DiagnosisList({
  version: 1,
  diagnoses: [
    { name: 'Granulomatosis with polyangiitis', aliases: ['GPA', "Wegener's granulomatosis"] },
    { name: 'Myocardial infarction', aliases: ['MI', 'heart attack'] },
    { name: 'Vasculitis' },
  ],
});

describe('DiagnosisList', () => {
  it('rejects a term listed twice, even across entries', () => {
    expect(
      () =>
        new DiagnosisList({
          version: 1,
          diagnoses: [{ name: 'Gout' }, { name: 'Podagra', aliases: ['gout.'] }],
        }),
    ).toThrow(/"gout" appears twice/);
  });

  it('finds every term of an entry from any of its names', () => {
    expect(list.synonymsOf('wegener s granulomatosis')).toEqual([
      'granulomatosis with polyangiitis',
      'gpa',
      'wegener s granulomatosis',
    ]);
    expect(list.synonymsOf('not a diagnosis')).toEqual([]);
  });

  it('serializes the whole list with no case data', () => {
    expect(JSON.parse(JSON.stringify(list))).toEqual({
      version: 1,
      diagnoses: [
        { name: 'Granulomatosis with polyangiitis', aliases: ['GPA', "Wegener's granulomatosis"] },
        { name: 'Myocardial infarction', aliases: ['MI', 'heart attack'] },
        { name: 'Vasculitis', aliases: [] },
      ],
    });
  });
});

describe('judgeAnswer with the diagnosis list', () => {
  const gpa = makeCase({
    accepted: ['granulomatosis with polyangiitis'],
    nearMiss: ['vasculitis', 'heart attack'],
  });

  it('accepts a synonym the case does not list', () => {
    expect(judgeAnswer(gpa, "Wegener's granulomatosis")).toBe('wrong');
    expect(judgeAnswer(gpa, "Wegener's granulomatosis", list)).toBe('correct');
    expect(judgeAnswer(gpa, 'GPA', list)).toBe('correct');
  });

  it('reads a synonym of a near miss as a near miss', () => {
    expect(judgeAnswer(gpa, 'MI', list)).toBe('nearMiss');
  });

  it("lets the case's own lists decide first", () => {
    const strict = makeCase({ accepted: ['inferior mi'], nearMiss: ['MI'] });
    expect(judgeAnswer(strict, 'MI', list)).toBe('nearMiss');
    expect(judgeAnswer(strict, 'heart attack', list)).toBe('nearMiss');
  });

  it('keeps an unknown answer wrong', () => {
    expect(judgeAnswer(gpa, 'gout', list)).toBe('wrong');
  });
});

describe('normalizeAnswer spelling folds', () => {
  it('drops accents and folds British ae and oe', () => {
    expect(normalizeAnswer('Guillain-Barré')).toBe('guillain barre');
    expect(normalizeAnswer('Sjögren syndrome')).toBe('sjogren syndrome');
    expect(normalizeAnswer('Subarachnoid haemorrhage')).toBe('subarachnoid hemorrhage');
    expect(normalizeAnswer('Oesophageal varices')).toBe('esophageal varices');
  });
});

describe('shared/diagnoses/diagnoses.json', () => {
  it('loads, with every term in one entry only', () => {
    expect(diagnoses.entries.length).toBeGreaterThan(400);
  });

  it("names every case's diagnosis, so autocomplete can offer it", async () => {
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      expect(diagnoses.synonymsOf(normalizeAnswer(caseData.diagnosis)), file).not.toEqual([]);
    }
  });

  it('never changes the verdict of an answer a case lists', async () => {
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      for (const answer of caseData.answers.accepted) {
        expect(judgeAnswer(caseData, answer, diagnoses), `${file}: ${answer}`).toBe('correct');
      }
      for (const answer of caseData.answers.nearMiss) {
        expect(judgeAnswer(caseData, answer, diagnoses), `${file}: ${answer}`).toBe('nearMiss');
      }
    }
  });

  it('never upgrades a near miss to correct through a synonym', async () => {
    // A synonym of a listed near miss must not also be a synonym of an
    // accepted answer, or the list would blur the case's specificity.
    for (const { file, caseData } of await readCaseFiles(casesDir)) {
      const accepted = new Set(
        caseData.answers.accepted.flatMap((answer) => [
          ...diagnoses.synonymsOf(normalizeAnswer(answer)),
        ]),
      );
      for (const near of caseData.answers.nearMiss) {
        const overlap = diagnoses.synonymsOf(normalizeAnswer(near)).filter((t) => accepted.has(t));
        expect(overlap, `${file}: ${near}`).toEqual([]);
      }
    }
  });

  it('pins every verdict the list adds to a case', async () => {
    // Synonym judging changes how cases score, and no physician signs this
    // file the way they sign a case. So every answer the list makes correct
    // or a near miss, beyond the case's own lists, is pinned here: an edit to
    // diagnoses.json that changes scoring changes this snapshot, which the
    // PR must call out for the reviewer. Update with: npx vitest run -u
    const added: Record<string, Record<string, string>> = {};
    for (const { caseData } of await readCaseFiles(casesDir)) {
      const listed = new Set(
        [...caseData.answers.accepted, ...caseData.answers.nearMiss].map(normalizeAnswer),
      );
      const extra: Record<string, string> = {};
      for (const entry of diagnoses.entries) {
        for (const term of [entry.name, ...entry.aliases]) {
          if (listed.has(normalizeAnswer(term))) continue;
          const verdict = judgeAnswer(caseData, term, diagnoses);
          if (verdict !== 'wrong') extra[term] = verdict;
        }
      }
      added[caseData.id] = extra;
    }
    await expect(`${JSON.stringify(added, null, 2)}\n`).toMatchFileSnapshot(
      './__snapshots__/synonymVerdicts.json',
    );
  });
});
