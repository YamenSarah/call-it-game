# How we work

Several agents work on this repo at once, each in its own thread and branch. These rules keep
their pull requests from colliding and keep quality even.

## Branches

- `main` is production. `staging` is the integration branch and deploys to the staging service.
- Every change is a branch off `staging` named `<area>/<short-topic>` (for example
  `app/share-grid`, `server/postgres-plays`) and a pull request into `staging`.
- Promote by opening a PR from `staging` to `main` once staging has been checked. That is a
  release (`release` skill): it bumps the version, gathers `changelog.d/` into `CHANGELOG.md`
  and marks the released features live in the features catalog.

## Areas, so parallel work does not collide

| Area | Owns | Shared files to touch carefully |
| --- | --- | --- |
| Daily case UI | `app/lib/daily_case/view/` | `case_page.dart` layout, goldens |
| Bedside / office scenes | `app/lib/bedside/`, later `app/lib/office/`, `app/assets/` | `BedsideGame` constructor |
| Game state | `app/lib/daily_case/bloc/`, `models/` | event and state classes used by both halves |
| Server API | `server/src/http/`, `server/src/plays/` | `app.config.ts` wiring |
| Persistence and accounts | `server/src/db/`, `server/src/auth/` (new) | `app.config.ts`, env vars |
| Cases | `shared/cases/`, `server/src/cases/caseSchema.ts` | the schema, which both sides read |
| CI and deploy | `.github/`, `Dockerfile`, `railway.json` | |

When a change needs a shared file another open PR also touches, keep your edit small and rebase
on `staging` before asking for review. Add new files rather than growing a shared one: a new
widget file, a new route file, a new test file.

## Definition of done for a PR

1. A `changelog.d/<branch>.md` entry describes the change (see `changelog.d/README.md`), and the
   features catalog lists any feature it adds or changes (see `CLAUDE.md`).
2. `scripts/check.sh` passes locally (lints, unit, bloc, widget, Flame and golden tests, server
   lint, typecheck, tests, build).
3. New behaviour has tests at the lowest level that can show it: scoring and judging in server
   unit tests, state changes in `blocTest`, UI in widget tests, scene reactions in
   `testWithGame`, layout in goldens.
4. You ran the `code-review` skill on your diff and fixed what it found.
5. The PR description says what changed, how it was tested, and whether goldens changed.
6. CI is green and the AI review's findings are fixed or answered.

## AI code review

Two layers:

- Before opening a PR, the author agent runs the `code-review` skill on its diff.
- On every PR, `.github/workflows/claude-review.yml` runs Claude Code as a reviewer and comments
  on the PR. It authenticates with Anthropic workload identity federation (the job's GitHub OIDC
  token is exchanged for a short-lived Claude API token), so no API key secret is needed. The
  federation rule, organization, service account and workspace ids are in the workflow file.

A person (Yamen) merges. Agents never merge their own PRs.
