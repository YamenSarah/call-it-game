---
name: steward
description: How a Call It change goes from branch to merged pull request - branch naming, checks, self review, PR description, CI, the AI review, and answering comments. Use when opening a PR, fixing CI, or answering review comments.
---

# Driving a pull request

1. Branch off the latest `staging`: `git fetch origin staging && git switch -c <area>/<topic>
   origin/staging`. Areas and shared hotspots are in `docs/workflow.md`.
2. Make the change with tests (`testing` skill). Keep the diff to one goal.
3. Run `scripts/check.sh`. It must pass.
4. Run the `code-review` skill on your diff and fix real findings.
5. Push and open a PR **into `staging`** (never `main`) with `.github/pull_request_template.md`
   filled in. Say whether goldens changed and why. Assign and request review from `YamenSarah`.
6. Watch the PR: CI (`CI` workflow: app, server, image jobs) and the `Claude code review`
   workflow, which comments on the PR.
7. Fix CI failures with new commits, never by skipping or deleting tests. For golden failures,
   download the `golden-failures` artifact and look at the diff first.
8. Answer every review comment: fix it, or reply why not. Resolve threads you fixed.
9. Don't merge your own PR. Yamen merges; staging deploys on merge.

If your PR and another open PR touch the same file, rebase on `staging` after the other merges
and re-run the checks.
