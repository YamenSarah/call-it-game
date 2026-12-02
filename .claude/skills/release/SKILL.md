---
name: release
description: Cut a Call It release - promote staging to main, bump the version, gather changelog.d/ into CHANGELOG.md, and update the features catalog. Use when promoting staging to production or when asked for a release, version bump, changelog or features catalog update.
---

# Releasing Call It

A release is the pull request that promotes `staging` to `main` (production). Only Yamen merges
it. Read the `deploy` skill for how the deploy itself is checked.

## Two records

| Record | Who it is for | Changes when |
| --- | --- | --- |
| `CHANGELOG.md` (built from `changelog.d/`) | People working on the repo | Only in a release |
| Features catalog (https://claude.ai/artifact/QqYrP2vXjTDMxotEvoLb51) | Marketing, SEO and planning agents, Yamen | Every PR that adds, changes or removes a feature, when it opens, merges to `staging`, and in every release |

Feature PRs never edit `CHANGELOG.md` or the version. Each adds `changelog.d/<branch>.md`
(format in `changelog.d/README.md`), so parallel PRs never conflict. `scripts/check.sh` and CI
run `node scripts/changelog.mjs --check`, which fails on a malformed file or on entries written
under `## [Unreleased]`.

## Cutting a release

On a branch off the latest `staging`:

1. Pick the version (semver; `0.x` until the public v1.0): patch for fixes only, minor for
   anything new or visibly changed.
2. Set it in both places, which must match: `version` in `server/package.json` (run
   `npm version <x.y.z> --no-git-tag-version` in `server/`, which updates the lockfile too) and
   `version: <x.y.z>+<n>` in `app/pubspec.yaml` (bump the build number `n` by one).
3. `node scripts/changelog.mjs` previews the section. Compare with
   `git log --oneline origin/main..origin/staging` and add a `changelog.d/` file for any merged
   PR that forgot one.
4. `node scripts/changelog.mjs <x.y.z>` writes `## [x.y.z] - <UTC date>` under `## [Unreleased]`
   and deletes the entry files. Entries are in file-name order within each heading: reorder or
   tighten the new section by hand if it reads better. Commit it with the deletions.
5. `scripts/check.sh`, then open that PR into `staging`. After it merges, open the release PR
   from `staging` into `main` with the new `CHANGELOG.md` section as its description and the PRs
   it carries. Yamen merges it.

## After production deploys

1. Check the deploy (`deploy` skill): `/health` and the page on the production domain.
2. Update the features catalog: read it with the Artifact tool (`action: "read"`), and in the
   `FEATURES` list at the top of its script change every `staging` entry, and any `review` entry whose PR
   merged into this release, to `live` with `since: "<x.y.z>"`, set `PROD_VERSION` to the new version and `UPDATED` to today. Republish
   to the same URL. If the Artifact tool isn't available, say so in the thread so someone else
   does it.
