---
name: deploy
description: How Call It gets from staging to production on Railway, how the Docker image is built, and how to check a deploy. Use when changing the Dockerfile, railway.json, environment variables, or promoting staging to main.
---

# Deploy

Read `docs/deploy.md` for the pipeline and variables. Short version:

- Railway builds the root `Dockerfile` (Flutter web stage, Node build stage, slim runtime) and
  health-checks `/health`. Staging tracks the `staging` branch, production tracks `main`.
- CI's `image` job builds the same image and smoke-tests `/health`, `/api/cases/today` and the
  web shell, so Dockerfile changes are verified before merge.
- New configuration is an environment variable with a safe local default, read in
  `server/src/app.config.ts`, listed in `docs/deploy.md`, and set in Railway for both
  environments. Never commit a secret.

## Checking a deploy

With the Railway MCP tools: `list-deployments` / `get-logs` for the service and environment, then
`curl https://<domain>/health` and load the page. After promoting to production, check the same
on the production domain.

## Promoting

Promoting `staging` to `main` is a release: follow the `release` skill (version, `CHANGELOG.md`
from `changelog.d/`, features catalog). Only Yamen merges it. Changing production (variables,
domains, databases) needs his go-ahead.
