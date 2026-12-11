# Deploy

## Pipeline

1. Before a PR into `staging`, the author runs `scripts/check.sh`: Flutter analyze, format
   check, all tests including goldens, and the server's lint, typecheck, tests and build. GitHub
   CI (`.github/workflows/ci.yml`, which also builds the Docker image) is paused for now and
   only runs manually.
2. Merging into `staging` deploys the staging service on Railway.
3. Merging `staging` into `main` deploys production.

Railway builds from the `Dockerfile` at the repo root (`railway.json` points to it) and checks
`/health`. Each Railway environment (staging, production) tracks its branch. "Wait for CI" is
off while CI is paused, so every merge deploys; a failing health check keeps the old deploy.

## Image

The `Dockerfile` has three stages: a Flutter stage that runs `flutter build web` (CanvasKit self-hosted, hashed file names), a Node stage
that builds the server, and a slim Node runtime that serves both on `$PORT` (8080 by default).

## Environment variables

| Variable | Default | Meaning |
| --- | --- | --- |
| `PORT` | `8080` | Port to listen on; Railway sets it |
| `CASES_DIR` | `shared/cases` | Folder of case JSON files |
| `WEB_DIR` | `app/build/web` | Flutter web build to serve |
| `DIAGNOSES_FILE` | `shared/diagnoses/diagnoses.json` | Diagnosis list for autocomplete and synonym judging |
| `SENTRY_DSN` | unset (off) | Sentry DSN for the server (`call-it-server` project) |
| `SENTRY_DSN_APP` | unset (off) | Sentry DSN for the web app (`call-it-app`), a build arg |
| `SENTRY_TRACES_SAMPLE_RATE` | `1` | Share of requests traced, 0 to 1. Staging 1, production 0.2 |
| `SENTRY_ENVIRONMENT` | `RAILWAY_ENVIRONMENT_NAME`, else `development` | Server only |
| `DATABASE_URL` | unset | Postgres; staging references the Railway `Postgres` service (`${{Postgres.DATABASE_URL}}`). Unset keeps players and plays in memory, lost on restart, so production must set it before launch |
| `APP_ENVIRONMENT` (web build) | `RAILWAY_ENVIRONMENT_NAME` | Compiled into the web app by the `Dockerfile`. `staging` shows the debug tools in Settings (cycle the bedside patient); anything else hides them. Build locally with `--dart-define=APP_ENVIRONMENT=staging` to see them |
| `CASE_PREVIEW` | unset (off) | `on` in staging only: serves `/preview`, an index of every case in review, and `/api/preview/*` so any case can be played from `/?case=<id>` without saving plays. Never set it in production: it serves cases no physician has approved |

Later: `JWT_SECRET`, `GOOGLE_CLIENT_ID`, `RESEND_API_KEY`. Set them in Railway, never in the
repo.

## Sentry

Two projects in the `yamen-sarah` org: `call-it-server` (Node, `@sentry/node`) and `call-it-app`
(Flutter web, `sentry_flutter`). Both send errors, traces and logs, tagged with the Railway
environment (`staging` or `production`) and the git commit as the release. Request bodies,
cookies and user fields are not sent, so answers and player ids stay out of Sentry.

- Server: `server/src/instrument.ts` runs first via `node --import` (see `npm start` and the
  `Dockerfile` CMD) so Express and http are instrumented. `console.log/warn/error` become Sentry
  logs. `Sentry.setupExpressErrorHandler` reports route errors.
- App: `app/lib/observability/sentry_setup.dart` wraps `runApp`; `SentryHttpClient` traces API
  calls. Settings are compiled in with `--dart-define`, so changing `SENTRY_DSN_APP` needs a
  rebuild (any Railway redeploy does that).
- Without a DSN (tests, local dev, CI) both are off.

## Setting up Railway the first time

Done on Dec 2, 2026. Railway project `call-it` (workspace "yamensarah's Projects"), one service
`call-it` built from this repo's `Dockerfile`, us-west2, one replica:

| Environment | Branch | Domain | Database |
| --- | --- | --- | --- |
| `staging` | `staging` | `call-it-staging.up.railway.app` | `Postgres` service, `DATABASE_URL` referenced |
| `production` | `main` | `call-it-production-8af3ef77.up.railway.app` | none yet |

"Wait for CI" is off in both while CI is paused (turn it back on with CI). Railway's
GitHub app must have access to this repo for pushes to deploy.

The server creates and migrates its tables on startup (`server/src/db/migrations.ts`), so a new
database needs no manual setup.
