---
name: steward
description: How a Call It change goes from branch to merged pull request - branch naming, changelog entry, local checks, self review, PR description, features catalog, merging your own PR into staging, and answering comments. Use when opening or merging a PR or answering review comments.
---

# Driving a pull request

1. Branch off the latest `staging`: `git fetch origin staging && git switch -c <area>/<topic>
   origin/staging`. Areas and shared hotspots are in `docs/workflow.md`.
2. Make the change with tests (`testing` skill). Keep the diff to one goal.
3. Add your changelog entry: a new file `changelog.d/<branch with / as ->.md` (format in
   `changelog.d/README.md`). Never edit `CHANGELOG.md` or the version; the release does.
4. Run `scripts/check.sh` and make it pass. GitHub CI and the AI review are paused for now
   (Dec 2, 2026), so this is the only gate: never merge with a failing or skipped check, and
   never skip or delete tests to get green. If you changed the `Dockerfile`, also build the
   image and hit `/health` (see the `deploy` skill).
5. Run the `code-review` skill on your diff and fix real findings.
6. Push and open a PR **into `staging`** (never `main`) with `.github/pull_request_template.md`
   filled in, stating that `scripts/check.sh` passed. Say whether goldens changed and why.
   Assign `YamenSarah` so he can see it.
7. If the PR adds, changes or removes something a player (or a marketer describing the game)
   would notice, update the features catalog
   (https://claude.ai/artifact/QqYrP2vXjTDMxotEvoLb51): read it with the Artifact tool, edit the
   `FEATURES` list and `UPDATED` at the top of its script, republish to the same URL. If you
   can't reach the Artifact tool, say so in the PR description.
8. **Merge it yourself** (Yamen's rule since Dec 2, 2026: no waiting on him for staging PRs).
   First bring it up to date: `git fetch origin staging && git merge origin/staging` (or rebase
   your own unshared branch), re-run `scripts/check.sh` if anything came in, and push. Then
   squash-merge into `staging`:
   `gh api -X PUT repos/YamenSarah/call-it-game/pulls/<n>/merge -f merge_method=squash`.
   Only stop and ask Yamen when the PR needs a manual step from him (a Railway or GitHub
   setting, a secret, a production change, a physician sign-off) and say exactly what it is.
9. After merging, set the catalog rows it touched to `status: "staging"`, `since: "next"`.
10. A merge to `staging` deploys straight away (Railway no longer waits for CI), so check the
    staging deploy: `curl https://call-it-staging.up.railway.app/health`.
11. Answer any review comment, even after merging: fix it in a follow-up PR (same steps), or
    reply why not.
12. To turn CI back on: restore the triggers in `.github/workflows/*.yml` and switch Railway
    "Wait for CI" on for both environments.

Releases (`staging` to `main`) are different: Yamen still merges those (`release` skill).

If your PR and another open PR touch the same file, merge `staging` into yours after the other
merges and re-run the checks before merging.
