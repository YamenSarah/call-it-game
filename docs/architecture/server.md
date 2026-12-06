# Server

One Node 24 process: Express 4 for the JSON API, Colyseus 0.16 for websockets (no rooms yet), and
the Flutter web build as static files. Entry: `server/src/index.ts`; wiring:
`server/src/app.config.ts`.

```
src/
  cases/      caseSchema.ts (zod schema, toCaseView strips answers), scoring.ts (judge + score),
              caseStore.ts (CaseStore interface, FileCaseStore reading shared/cases)
  plays/      playService.ts (plays, one per player per local date; the server is the judge),
              streaks.ts (shift streak with a weekly call-out, pure)
  db/         store.ts (Store interface), memoryStore.ts, postgresStore.ts, migrations.ts,
              index.ts (createStore: Postgres when DATABASE_URL is set, else memory)
  auth/       guest.ts (guest player cookie; accounts link to the same player id later)
  http/       api.ts (routes under /api)
```

## API

| Route | Does |
| --- | --- |
| `GET /health` | `{ ok: true }` for Railway's health check |
| `GET /api/cases/today?date=YYYY-MM-DD` | The player's play of their local-date case, started on first ask and resumed after. Returns the case without answers, `playId`, and `progress` (`flipped` cards in order, `wrong`, `nearMisses`, `finished`, plus `debrief` once finished) so a reload resumes |
| `POST /api/plays/:playId/flip` | Body `{ card }`. Records a flipped card (at most the case's tokens; a repeat is a no-op). Returns `{ flipped }`. 409 once the case is over |
| `POST /api/plays/:playId/call` | Body `{ answer, flipped }`. Returns `{ verdict }`, plus `debrief` (diagnosis, pearl, author, score, label, solved, `xpGained`, `career`, `rankUp`, `locker`) when the case ends. The score counts every card in `flipped` or recorded by `/flip`. Another player's play is a 404 |
| `GET /api/me/stats?date=YYYY-MM-DD` | `played`, `solved`, `solveRate` (%), `averageScore`, `labels` (count per result label), `streak` (`current`, `best`, `callOutAvailable`), `career` (`xp`, `rank`, `next`), `locker` (`stamps`, `achievements`), `lastPlayed` |

Zebra Friday (`server/src/cases/variant.ts`): undated zebra cases only rotate in on Fridays, and a
zebra played on a Friday has 3 tokens and pays 1.5x its score (the result label reads the raw
score). The case view says `variant: "zebraFriday"` or `"daily"`.

`date` is the player's local date and must be a real day within one day of the server's UTC date
(time zones span UTC-12 to UTC+14). Without it the server's UTC date is used. Dates only move
forward for a player: after playing a day, an earlier day is refused (409). So at most one extra
day (tomorrow's case) is reachable early.

## Players and persistence

The player comes from the `callit_player` cookie (HttpOnly, SameSite=Lax, Secure over HTTPS,
about 400 days, refreshed each visit). Only `GET /api/cases/today` creates a new guest when the
cookie is missing or unknown; the other routes treat such a visitor as having no plays, so bots
do not fill the players table. Accounts will attach to this player id so a guest keeps their
stats. The cookie is same-origin: a client on another origin (for example `flutter run` against
the API on another port) would need CORS with credentials, which we do not enable.

Card flips are recorded as they happen (`/flip`, the `cards` column), so a reload can't take
one back. Known gap: findings still reach the client up front, so a custom client that never
calls `/flip` and sends `flipped: []` can still score as if it saw nothing.

A player has at most one play per local date (unique index in Postgres). Calls save with a
version check, so two tabs calling at once cannot double count; the loser gets a 409.

Streak rule (GDD "Shift streak"): consecutive days with a finished case, any result. One missed
day per ISO week is covered by a free call-out; two missed days in a row break it.

Postgres migrations live in `src/db/migrations.ts` and run on startup under an advisory lock.
Never edit a shipped migration; append a new one. `src/db/store.test.ts` runs the same contract
against both stores; the Postgres half needs `TEST_DATABASE_URL` (CI provides one).

Scoring follows the GDD: `max(0, 100 - 15F - 25W - 5N) + 10` if there were no wrong calls, and
three wrong calls end the case with 0 ("Transferred"). Each case names its `decidingChecks`, the
cards that rule out what the rest of the workup leaves open. A right call made before any of them
is flipped is a "Lucky guess": a quarter of the base score and no clean-call bonus (`isConfirmed` in
`src/cases/scoring.ts`). The debrief names the deciding checks; the case view never does.

## What comes next

- Cases in Postgres (scheduling by date) behind the same `CaseStore` interface.
- Accounts: guest first, then Google sign-in and email links via Resend, borrowing the WordLevs
  approach without sharing code.
- Rooms: real-time features (live case races) register a Colyseus room in
  `initializeGameServer`.
- The server never sends `accepted`, `nearMiss`, `diagnosis`, `pearl` or `keyClue` before a case
  ends; `toCaseView` is the only way a case leaves the server during play, and
  `src/http/api.test.ts` checks it.
