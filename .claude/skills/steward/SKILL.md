---
name: steward
description: How a Call It change goes from branch to merged pull request - branch naming, local checks, self review, PR description, and answering comments. Use when opening a PR or answering review comments.
---

# Driving a pull request

1. Branch off the latest `staging`: `git fetch origin staging && git switch -c <area>/<topic>
   origin/staging`. Areas and shared hotspots are in `docs/workflow.md`.
2. Make the change with tests (`testing` skill). Keep the diff to one goal.
3. Run `scripts/check.sh` and make it pass. GitHub CI and the AI review are paused for now
   (Dec 2, 2026), so this is the only gate before Yamen merges: never open a PR with a failing
   or skipped check, and never skip or delete tests to get green. If you changed the
   `Dockerfile`, also build the image and hit `/health` (see the `deploy` skill).
4. Run the `code-review` skill on your diff and fix real findings.
5. Push and open a PR **into `staging`** (never `main`) with `.github/pull_request_template.md`
   filled in, stating that `scripts/check.sh` passed. Say whether goldens changed and why.
   Assign and request review from `YamenSarah`.
6. Answer every review comment: fix it (re-run `scripts/check.sh`), or reply why not. Resolve
   threads you fixed.
7. A merge to `staging` deploys straight away (Railway no longer waits for CI), so check the
   staging deploy after your PR merges: `curl https://call-it-staging.up.railway.app/health`.
8. To turn CI back on: restore the triggers in `.github/workflows/*.yml` and switch Railway
   "Wait for CI" on for both environments.
9. Don't merge your own PR. Yamen merges; staging deploys on merge.

If your PR and another open PR touch the same file, rebase on `staging` after the other merges
and re-run the checks.
