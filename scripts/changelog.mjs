#!/usr/bin/env node
// Builds CHANGELOG.md from per-PR entry files in changelog.d/, so parallel pull requests never
// edit the same lines. See changelog.d/README.md and the `release` skill.
//
//   node scripts/changelog.mjs              print the next release's section (nothing is written)
//   node scripts/changelog.mjs --check      fail on a malformed entry file, or on entries written
//                                           straight into CHANGELOG.md under [Unreleased]
//   node scripts/changelog.mjs 0.2.0        release: write `## [0.2.0] - <UTC date>` into
//                                           CHANGELOG.md and delete the entry files
//
// No dependencies, so it runs anywhere Node does (CI's server job, scripts/check.sh).

import { existsSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

/** Allowed headings, in the order they appear in a release (Keep a Changelog 1.1). */
export const KINDS = ['Added', 'Changed', 'Deprecated', 'Removed', 'Fixed', 'Security'];

const UNRELEASED_HEADING = '## [Unreleased]';

/**
 * Reads one entry file into `{ Added: '- ...', Fixed: '- ...' }`.
 * Throws with the file name when the shape is wrong, so `--check` can point at it.
 */
export function parseEntry(text, source) {
  const byKind = new Map();
  let kind = null;
  text.split(/\r?\n/).forEach((line, index) => {
    const where = `${source}:${index + 1}`;
    const heading = /^(#+)\s+(.*?)\s*$/.exec(line);
    if (heading) {
      if (heading[1] !== '###') {
        throw new Error(`${where}: use only "### <kind>" headings, found "${line}"`);
      }
      if (!KINDS.includes(heading[2])) {
        throw new Error(`${where}: "### ${heading[2]}" is not one of ${KINDS.join(', ')}`);
      }
      kind = heading[2];
      if (!byKind.has(kind)) byKind.set(kind, []);
      return;
    }
    if (kind === null) {
      if (line.trim() !== '') throw new Error(`${where}: text before the first ### heading`);
      return;
    }
    byKind.get(kind).push(line);
  });

  const entry = {};
  for (const [k, lines] of byKind) {
    const body = lines.join('\n').trim();
    if (body !== '') entry[k] = body;
  }
  if (Object.keys(entry).length === 0) throw new Error(`${source}: no entries`);
  return entry;
}

/** Joins parsed entries into one release body, grouped by kind in KINDS order. */
export function mergeEntries(entries) {
  return KINDS.filter((k) => entries.some((e) => e[k]))
    .map((k) => `### ${k}\n\n${entries.filter((e) => e[k]).map((e) => e[k]).join('\n')}`)
    .join('\n\n');
}

/** Locates the [Unreleased] section: where its body starts and where the next `## ` begins. */
export function findUnreleased(changelog) {
  const at = changelog.indexOf(UNRELEASED_HEADING);
  if (at === -1) throw new Error(`CHANGELOG.md is missing the "${UNRELEASED_HEADING}" heading`);
  const bodyStart = at + UNRELEASED_HEADING.length;
  const next = changelog.indexOf('\n## ', bodyStart);
  return { bodyStart, bodyEnd: next === -1 ? changelog.length : next + 1 };
}

/** Anything written under [Unreleased] other than HTML comments. */
export function strayUnreleased(changelog) {
  const { bodyStart, bodyEnd } = findUnreleased(changelog);
  return changelog
    .slice(bodyStart, bodyEnd)
    .replace(/<!--[\s\S]*?-->/g, '')
    .trim();
}

/** Returns CHANGELOG.md with a new `## [version] - date` section right under [Unreleased]. */
export function insertRelease(changelog, version, date, body) {
  const { bodyStart, bodyEnd } = findUnreleased(changelog);
  const comments = changelog.slice(bodyStart, bodyEnd).match(/<!--[\s\S]*?-->/g) ?? [];
  const kept = comments.length ? `${comments.join('\n')}\n\n` : '';
  const rest = changelog.slice(bodyEnd);
  return (
    `${changelog.slice(0, bodyStart)}\n\n${kept}## [${version}] - ${date}\n\n${body}\n` +
    (rest ? `\n${rest}` : '')
  );
}

/** Version strings the release must agree with: server/package.json and app/pubspec.yaml. */
export function shippedVersions(root) {
  const server = JSON.parse(readFileSync(join(root, 'server/package.json'), 'utf8')).version;
  const pubspec = readFileSync(join(root, 'app/pubspec.yaml'), 'utf8');
  const app = /^version:\s*([0-9.]+)/m.exec(pubspec)?.[1];
  return { server, app };
}

function entryFiles(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir)
    .filter((name) => name.endsWith('.md') && name !== 'README.md')
    .sort()
    .map((name) => ({ path: join(dir, name), name }));
}

function run(args, root) {
  const changelogPath = join(root, 'CHANGELOG.md');
  const changelog = readFileSync(changelogPath, 'utf8');
  const files = entryFiles(join(root, 'changelog.d'));
  const entries = files.map((f) => parseEntry(readFileSync(f.path, 'utf8'), `changelog.d/${f.name}`));
  const stray = strayUnreleased(changelog);

  if (args[0] === '--check') {
    if (stray) {
      throw new Error(
        'CHANGELOG.md has entries under [Unreleased]. Put them in a new file in changelog.d/ ' +
          '(see changelog.d/README.md); only a release writes CHANGELOG.md.',
      );
    }
    console.log(`changelog.d: ${files.length} entry file(s), all well-formed`);
    return;
  }

  if (stray) entries.push(parseEntry(stray, 'CHANGELOG.md [Unreleased]'));
  const body = mergeEntries(entries);
  const version = args[0];
  if (!version) {
    console.log(body || '(no unreleased entries)');
    return;
  }

  if (!/^\d+\.\d+\.\d+$/.test(version)) throw new Error(`"${version}" is not a version like 0.2.0`);
  if (changelog.includes(`## [${version}]`)) throw new Error(`CHANGELOG.md already has ${version}`);
  if (!body) throw new Error('Nothing to release: changelog.d/ has no entry files');
  const shipped = shippedVersions(root);
  if (shipped.server !== version || shipped.app !== version) {
    throw new Error(
      `Bump the version first: server/package.json is ${shipped.server}, ` +
        `app/pubspec.yaml is ${shipped.app}, both must be ${version} (release skill, step 2)`,
    );
  }

  const date = new Date().toISOString().slice(0, 10);
  writeFileSync(changelogPath, insertRelease(changelog, version, date, body));
  for (const f of files) rmSync(f.path);
  console.log(`CHANGELOG.md: added [${version}] - ${date} from ${files.length} entry file(s)`);
}

const self = fileURLToPath(import.meta.url);
if (process.argv[1] && resolve(process.argv[1]) === self) {
  try {
    run(process.argv.slice(2), resolve(dirname(self), '..'));
  } catch (error) {
    console.error(error.message);
    process.exit(1);
  }
}
