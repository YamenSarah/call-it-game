import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { FileCaseStore } from './caseStore.js';

const casesDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../shared/cases',
);

describe('shared/cases', () => {
  it('every case file passes the schema', async () => {
    // load() throws with the file name and the problem if any case is invalid.
    await expect(FileCaseStore.load(casesDir)).resolves.toBeInstanceOf(FileCaseStore);
  });
});
