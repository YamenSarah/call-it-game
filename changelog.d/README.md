# Unreleased changes

Every pull request with a change worth noting adds **its own new file** here. It never edits
`CHANGELOG.md`: parallel pull requests then never touch the same lines, so they never conflict
over the changelog. When `staging` is promoted to `main`, the release (`release` skill) gathers
every file into `CHANGELOG.md` under the new version and deletes them.

**Name:** your branch name with `/` turned into `-`, e.g. `changelog.d/app-share-grid.md` or
`changelog.d/claude-project-thread-0iavb4.md`. Edit only your own file.

**Content:** one or more `### Added`, `### Changed`, `### Deprecated`, `### Removed`, `### Fixed`
or `### Security` headings, each followed by bullets. Nothing before the first heading and no
other headings. Lead each bullet with a bold one-line summary of what changed for players or for
the people working on the repo, then the detail that a reader of the changelog in six months
needs: what, why, numbers, new endpoints, variables or events, and anything switched off.

```markdown
### Added

- **Share grid on the debrief.** Players copy a spoiler-free grid of the cards they flipped,
  hearts left, score and label. Never names the diagnosis.

### Fixed

- **Debrief lost on reload.** ...
```

Chores (tests only, refactors, dependency bumps) can skip a file, or add a short `### Changed`
bullet if someone would want to know later.

Commands (run from the repo root):

- `node scripts/changelog.mjs` prints what the next release's section will say.
- `node scripts/changelog.mjs --check` checks every file here and fails if anyone wrote under
  `## [Unreleased]` in `CHANGELOG.md`. `scripts/check.sh` and CI run it.
- `node scripts/changelog.mjs 0.2.0` writes the release (release only).
