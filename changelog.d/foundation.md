### Added

- **Play the daily case.** One case a day from `GET /api/cases/today`: chief complaint, vitals,
  five workup cards to flip, a diagnosis box with three hearts, and a debrief with the diagnosis,
  score and teaching pearl. The server judges every call (`POST /api/plays/:playId/call`) and
  scores it with the GDD formula; answers never reach the client. Plays are kept in memory.
- **Bedside scene.** A Flame scene of the patient above the cards, drawn with placeholder shapes
  until the art style is picked. It renders the same `CaseBloc` state as the widgets.
- **Fits phone to desktop.** The case screen is laid out and golden-tested at the five WordLevs
  viewports.
- **Foundation for parallel work.** Flutter 3.50 + Flame 1.38 web client, TypeScript server
  (Express 4 + Colyseus 0.16, Node 24) serving the web build from one process, the zod case
  format in `shared/cases/` with one demo case (not physician-reviewed), CI (analyze, format,
  tests with goldens, server lint/typecheck/tests/build, Docker smoke test), an AI review on
  every PR, the Railway `Dockerfile`, `CLAUDE.md`, `docs/` and agent skills (PR #1).
