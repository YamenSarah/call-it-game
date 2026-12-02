# Call It

A daily clinical case game: one patient a day, flip workup cards, make the call.
"Call It" is a working name; see `docs/renaming.md` before changing it.

Product docs live outside the repo. Start at the hub, which links everything else:

- Hub (decisions, MVP plan, doc index): https://claude.ai/artifact/4WD8wkGdytzT5ohTAGwyPq
- GDD (rules, scoring, look and feel): https://claude.ai/artifact/Prq7oceo1osYgnNwuw7kCf
- Product plan: https://claude.ai/artifact/VPz9xACrqTyY39vgnKF7gs
- Features catalog (what is live, on staging, in review): https://claude.ai/artifact/QqYrP2vXjTDMxotEvoLb51

## Layout

- `app/` Flutter 3.50 + Flame 1.38 client, web first. Feature folders under `lib/`:
  `daily_case/` (bloc, models, data, view), `office/` (the home screen and its Flame scene),
  `bedside/` (the case's Flame scene), `menu/` (splash, title, help), `settings/`, `stats/`,
  `audio/` (sound effects and music),
  and `ui/` (the UI kit every screen is built from; `docs/ui-kit.md`).
- `server/` TypeScript API and game server: Express 4 + Colyseus 0.16 on Node 24, zod, vitest.
  The server is the only judge of answers and scores; answers never reach the client.
- `shared/cases/` case JSON files, validated by `server/src/cases/caseSchema.ts`.
- `docs/` architecture notes and how-tos. `docs/architecture/flutter-flame-bloc.md` explains how
  bloc and Flame fit together; read it before touching either.

In production one Node process on port 8080 serves the API, the Colyseus websocket and the
Flutter web build (see `Dockerfile`).

## Commands

```bash
scripts/check.sh                # every check (app + server), required before a PR; `app` or `server` for one
node scripts/changelog.mjs      # preview the next release's changelog from changelog.d/
# app/
flutter analyze --fatal-infos   # lints (very_good_analysis)
flutter test                    # unit, bloc, widget, Flame and golden tests
flutter test --tags golden      # goldens only
flutter test --update-goldens --tags golden   # after an intended layout change
flutter build web --no-web-resources-cdn --web-content-hash   # -> app/build/web, served by the server
# server/
npm run dev                     # API on :8080 with reload (serves app/build/web if built)
npm run lint && npm run typecheck && npm test
```

Run the app against a local server: build the web app as above, then `npm run dev` in `server/`, open
http://localhost:8080. For `flutter run -d web-server` against the API on another port, pass
`--dart-define=API_BASE_URL=http://localhost:8080/`; the guest cookie does not cross origins, so
calls there fail with "Unknown play". Serve the build from the server to play a case end to end.

## Rules

- Pull requests target `staging`; `main` is production. Merging to `staging` deploys staging on
  Railway, merging `staging` to `main` deploys production (a release: `release` skill).
- Note every notable change in a new file of your own, `changelog.d/<branch>.md` (format in
  `changelog.d/README.md`). Never edit `CHANGELOG.md` or the version outside a release: PRs all
  adding to the same spot is what causes changelog merge conflicts, and `scripts/check.sh` rejects
  it.
- Keep the features catalog current (link above). It lists every player-facing feature as live,
  on staging or in review, and marketing and SEO agents rely on it. When your work adds, changes
  or removes a feature (PR opened, merged to `staging`, released to `main`), update it in the same
  piece of work: read it with the Artifact tool, edit the `FEATURES` list and `UPDATED` at the top
  of its script, and republish to the same link. If you can't reach the Artifact tool, say so in
  the PR description.
- Before opening a PR, run `scripts/check.sh` (it must pass) and the `code-review` skill on your
  diff, and say so in the PR. GitHub CI and the AI review are paused for now, so these local
  checks are the only gate. See the `steward` skill.
- Merge your own PR into `staging` once it is up to date with `staging` and the checks pass
  (Yamen's rule since Dec 2, 2026). Ask Yamen only when a PR needs a manual step from him.
  Releases from `staging` to `main` still go through him.
- Game rules and scoring live in the server and in blocs, never in Flame components. Flame
  components render bloc state and dispatch events. Load `flutter-flame-bloc` before writing
  either.
- Every layout change keeps the goldens passing at the five viewports in
  `app/test/helpers/viewports.dart` (the same as WordLevs). Update goldens only for an intended
  change and say so in the PR.
- Use `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- Build screens from the UI kit in `app/lib/ui/` (`PixelPanel`, `PixelButton`, `PixelSheet`,
  `GameText`, `Palette`, `Space`), not raw Material widgets, colours or font sizes. Numbers use
  `GameText.number`, clinical text uses the body face. A new component goes in the kit and its
  gallery (`docs/ui-kit.md`).
- The office is a stage, not a control surface: the player acts through the Flutter UI, and
  the scene only plays scripts (`docs/art.md`).
- Keep this codebase independent of WordLevs: borrow patterns, never import or share code.
- Cases carry clinical content. Only `approved`, `scheduled` or `live` cases are served, and only a
  physician reviewer moves a case to `approved`. See the `case-authoring` skill.
- Never commit secrets. Configuration comes from environment variables (see `docs/deploy.md`).

## Skills

In `.claude/skills/`. Ours: `flutter-flame-bloc`, `testing`, `run-locally`, `steward`, `deploy`,
`release`, `case-authoring`. Official, installed with `npx skills` (see `skills-lock.json`, update with
`npx skills update -p`): `flame-best-practices`, `flame-cli`, `flutter-*` and `dart-*`.
`flame-best-practices` is written for Flame 2 (still a dev release); `flutter-flame-bloc` says
where it differs from the Flame 1.38 we use.

## Art

Pixel art and sound from PixelLab. Constants: office 64x32 isometric tiles on an 8x8 floor,
176px walls, office canvas 544x480 with characters about 103 px tall on 112 px canvases, walking
tile by tile (doubled Dec 2, 2026 for sharper sprites); bedside scene 192x144 shown at 2x. The
office layout is the Tiled map `app/assets/maps/intern_office.tmj`; render it with
`tool/office/render_map.py`. Style locked Dec 2, 2026 (office cozy warm, bedside clean clinical
warmed, calm patients); rules and asset provenance in `docs/art.md`.
