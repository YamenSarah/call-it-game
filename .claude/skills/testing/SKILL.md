---
name: testing
description: Which tests exist in Call It, where a new test goes, and how to run lints, unit, bloc, widget, Flame and golden tests locally. Use when writing or fixing tests, or before saying a change is verified.
---

# Testing Call It

Everything CI runs: `scripts/check.sh` (or `scripts/check.sh app` / `scripts/check.sh server`).
Flutter runs tests on the VM with the web-safe code paths; no device or browser is needed.

## App (`app/`)

| What | Where | Tool |
| --- | --- | --- |
| Bloc logic | `test/<feature>/*_bloc_test.dart` | `blocTest` with `FakeCaseRepository` (`test/helpers/fakes.dart`) |
| Widgets and flows | `test/<feature>/*_page_test.dart` | `testWidgets`, `pumpWithBloc` (`test/helpers/pump_app.dart`) |
| Flame components | `test/bedside/*_test.dart` | `testWithGame` + `MockBloc` + `whenListen`, then `await game.ready()` |
| Layout at 5 viewports | `test/<feature>/*_golden_test.dart`, images in `goldens/` | `matchesGoldenFile`, tagged `golden` |

Commands, from `app/`:

```bash
flutter analyze --fatal-infos
dart format lib test
flutter test                                   # all
flutter test test/daily_case/case_bloc_test.dart
flutter test --tags golden
flutter test --update-goldens --tags golden    # only for an intended layout change
```

Rules:

- Create blocs inside the `testWidgets` body, not in `setUp`; otherwise state changes happen
  outside the fake-async zone and the UI never updates.
- Goldens use `TestViewport` (`test/helpers/viewports.dart`): iphone-se 375x553, iphone-16
  393x659, android-small 360x640, phone-landscape 844x340, chromebook 1366x657 (the WordLevs
  set). Render the page with `showScene: false`; the game loop never settles.
- Golden text renders in the Ahem test font (boxes), so goldens check layout, not typography. An
  overflow fails the test before the image comparison; fix the layout, don't hide the error.
- When a golden fails, look at `test/**/failures/*` (the diff images) before updating.
- Mock with `mocktail` (`MockBloc` from `bloc_test`). Don't add `mockito`/`build_runner`, even
  though the `dart-generate-test-mocks` skill suggests them.

## Server (`server/`)

Vitest tests sit next to the code as `*.test.ts`. `src/http/api.test.ts` drives the router with
supertest; `src/cases/sharedCases.test.ts` validates every file in `shared/cases`.

```bash
npm run lint && npm run typecheck && npm test
npx vitest run src/cases/scoring.test.ts
```

API tests use `MemoryStore` and pin the clock with `PlayService`'s `now` option. Storage behaviour
goes in `src/db/store.test.ts`, which runs one contract against both stores. Its Postgres half
runs only with `TEST_DATABASE_URL` set to a database it may empty (CI starts one), for example
`TEST_DATABASE_URL=postgres://postgres:postgres@localhost:5432/callit_test npm test`.

## After a failure

Re-run only the failing file while fixing it, then the whole suite once at the end.
