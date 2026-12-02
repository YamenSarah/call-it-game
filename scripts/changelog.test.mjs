// Tests for scripts/changelog.mjs. Run with `node --test scripts/` (scripts/check.sh and CI do).
import assert from 'node:assert/strict';
import { test } from 'node:test';

import {
  findUnreleased,
  insertRelease,
  mergeEntries,
  parseEntry,
  strayUnreleased,
} from './changelog.mjs';

const HEAD = '# Changelog\n\nIntro.\n\n## [Unreleased]\n\n<!-- no entries here -->\n';

test('parses an entry file by kind', () => {
  const entry = parseEntry('\n### Added\n\n- **A.** One.\n- **B.** Two.\n\n### Fixed\n\n- C.\n', 'x.md');
  assert.deepEqual(entry, { Added: '- **A.** One.\n- **B.** Two.', Fixed: '- C.' });
});

test('repeated headings in one file are combined', () => {
  assert.deepEqual(parseEntry('### Added\n- A\n### Added\n- B\n', 'x.md'), { Added: '- A\n- B' });
});

test('rejects unknown kinds, other heading levels, leading text and empty files', () => {
  assert.throws(() => parseEntry('### New\n- A\n', 'x.md'), /x\.md:1: "### New" is not one of/);
  assert.throws(() => parseEntry('## Added\n- A\n', 'x.md'), /only "### <kind>" headings/);
  assert.throws(() => parseEntry('#### Added\n- A\n', 'x.md'), /only "### <kind>" headings/);
  assert.throws(() => parseEntry('hello\n### Added\n- A\n', 'x.md'), /x\.md:1: text before/);
  assert.throws(() => parseEntry('### Added\n\n', 'x.md'), /x\.md: no entries/);
});

test('merges entries in Keep a Changelog order, files in the order given', () => {
  const body = mergeEntries([
    { Fixed: '- f1', Added: '- a1' },
    { Added: '- a2', Security: '- s2' },
  ]);
  assert.equal(body, '### Added\n\n- a1\n- a2\n\n### Fixed\n\n- f1\n\n### Security\n\n- s2');
  assert.equal(mergeEntries([]), '');
});

test('comments under [Unreleased] are not stray entries, bullets are', () => {
  assert.equal(strayUnreleased(HEAD), '');
  assert.equal(strayUnreleased(`${HEAD}\n### Added\n\n- oops\n`), '### Added\n\n- oops');
  assert.equal(strayUnreleased(`${HEAD}\n## [0.1.0] - 2026-12-01\n\n### Added\n\n- old\n`), '');
  assert.throws(() => findUnreleased('# Changelog\n'), /missing the "## \[Unreleased\]"/);
});

test('a release goes right under [Unreleased], keeping its comment and older releases', () => {
  const older = `${HEAD}\n## [0.1.0] - 2026-12-01\n\n### Added\n\n- old\n`;
  const out = insertRelease(older, '0.2.0', '2026-12-09', '### Fixed\n\n- new');
  assert.equal(
    out,
    '# Changelog\n\nIntro.\n\n## [Unreleased]\n\n<!-- no entries here -->\n\n' +
      '## [0.2.0] - 2026-12-09\n\n### Fixed\n\n- new\n\n' +
      '## [0.1.0] - 2026-12-01\n\n### Added\n\n- old\n',
  );
  const first = insertRelease(HEAD, '0.1.0', '2026-12-02', '### Added\n\n- a');
  assert.equal(
    first,
    '# Changelog\n\nIntro.\n\n## [Unreleased]\n\n<!-- no entries here -->\n\n' +
      '## [0.1.0] - 2026-12-02\n\n### Added\n\n- a\n',
  );
  assert.equal(strayUnreleased(first), '');
});
