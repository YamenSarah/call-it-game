---
name: steward
description: How a Call It change goes from branch to merged pull request - branch naming, changelog entry, checks, self review, PR description, features catalog, CI, the AI review, and answering comments. Use when opening a PR, fixing CI, or answering review comments.
---

# Driving a pull request

1. Branch off the latest `staging`: `git fetch origin staging && git switch -c <area>/<topic>
   origin/staging`. Areas and shared hotspots are in `docs/workflow.md`.
2. Make the change with tests (`testing` skill). Keep the diff to one goal.
3. Add your changelog entry: a new file `changelog.d/<branch with / as ->.md` (format in
   `changelog.d/README.md`). Never edit `CHANGELOG.md` or the version; the release does.
4. Run `scripts/check.sh`. It must pass.
5. Run the `code-review` skill on your diff and fix real findings.
6. Push and open a PR **into `staging`** (never `main`) with `.github/pull_request_template.md`
   filled in. Say whether goldens changed and why. Assign and request review from `YamenSarah`.
7. If the PR adds, changes or removes something a player (or a marketer describing the game)
   would notice, add or update its row in the features catalog (https://claude.ai/artifact/QqYrP2vXjTDMxotEvoLb51) with
   `status: "review"` and `since: "PR #<n>"`: read it with the Artifact tool, edit the
   `FEATURES` list and `UPDATED` at the top of its script, republish to the same URL. If you
   can't reach the Artifact tool, say so in the PR description.
8. Watch the PR: CI (`CI` workflow: app, server, image jobs) and the `Claude code review`
   workflow, which comments on the PR.
9. Fix CI failures with new commits, never by skipping or deleting tests. For golden failures,
   download the `golden-failures` artifact and look at the diff first.
10. Answer every review comment: fix it, or reply why not. Resolve threads you fixed.
11. Don't merge your own PR. Yamen merges; staging deploys on merge. When your PR merges, move
    its features catalog rows from `review` to `staging` (`since: "next"`) the same way.

If your PR and another open PR touch the same file, rebase on `staging` after the other merges
and re-run the checks.
