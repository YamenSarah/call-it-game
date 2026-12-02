# Deploy

## Pipeline

1. A PR into `staging` runs CI (`.github/workflows/ci.yml`): Flutter analyze, format check, all
   tests including goldens, a web build, and the server's lint, typecheck, tests and build. It
   also builds the Docker image, so a broken Dockerfile fails before merge.
2. Merging into `staging` deploys the staging service on Railway.
3. Merging `staging` into `main` deploys production.

Railway builds from the `Dockerfile` at the repo root (`railway.json` points to it) and checks
`/health`. Each Railway environment (staging, production) tracks its branch with "Wait for CI"
on, so a red build never deploys.

## Image

The `Dockerfile` has three stages: a Flutter stage that runs `flutter build web` (CanvasKit self-hosted, hashed file names), a Node stage
that builds the server, and a slim Node runtime that serves both on `$PORT` (8080 by default).

## Environment variables

| Variable | Default | Meaning |
| --- | --- | --- |
| `PORT` | `8080` | Port to listen on; Railway sets it |
| `CASES_DIR` | `shared/cases` | Folder of case JSON files |
| `WEB_DIR` | `app/build/web` | Flutter web build to serve |
| `DATABASE_URL` | unset | Postgres connection string. Unset keeps players and plays in memory, lost on restart; staging and production must set it |

Later: `JWT_SECRET`, `GOOGLE_CLIENT_ID`, `RESEND_API_KEY`,
`SENTRY_DSN`. Set them in Railway, never in the repo.

## Setting up Railway the first time

Create a project with one service from the GitHub repo, then two environments: `staging` tracking
the `staging` branch and `production` tracking `main`. Generate a Railway domain for each. Add a
Postgres database to each environment and set the service's `DATABASE_URL` to
`${{Postgres.DATABASE_URL}}` (the private network URL). The server creates and migrates its tables
on startup (`server/src/db/migrations.ts`).
