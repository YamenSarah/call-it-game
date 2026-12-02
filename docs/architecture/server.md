# Server

One Node 24 process: Express 4 for the JSON API, Colyseus 0.16 for websockets (no rooms yet), and
the Flutter web build as static files. Entry: `server/src/index.ts`; wiring:
`server/src/app.config.ts`.

```
src/
  cases/      caseSchema.ts (zod schema, toCaseView strips answers), scoring.ts (judge + score),
              caseStore.ts (CaseStore interface, FileCaseStore reading shared/cases)
  plays/      playService.ts (one player's attempt at one case; the server is the judge)
  http/       api.ts (routes under /api)
```

## API

| Route | Does |
| --- | --- |
| `GET /health` | `{ ok: true }` for Railway's health check |
| `GET /api/cases/today?date=YYYY-MM-DD` | Starts a play of the player's local-date case. Returns the case without answers, plus `playId` |
| `POST /api/plays/:playId/call` | Body `{ answer, flipped }`. Returns `{ verdict }`, plus `debrief` (diagnosis, pearl, author, score, label) when the case ends |

Scoring follows the GDD: `max(0, 100 - 15F - 25W - 5N) + 10` if there were no wrong calls, and
three wrong calls end the case with 0 ("Transferred").

## What comes next

- Persistence: a Postgres `CaseStore` and `PlayService` behind the same interfaces, with plays
  tied to a guest or account id. Until then plays are in memory and lost on restart.
- Accounts: guest first, then Google sign-in and email links via Resend, borrowing the WordLevs
  approach without sharing code.
- Rooms: real-time features (live case races) register a Colyseus room in
  `initializeGameServer`.
- The server never sends `accepted`, `nearMiss`, `diagnosis`, `pearl` or `keyClue` before a case
  ends; `toCaseView` is the only way a case leaves the server during play, and
  `src/http/api.test.ts` checks it.
