### Added

- **Postgres persistence.** The server stores players and plays in Postgres when `DATABASE_URL`
  is set and creates or migrates its tables on startup. Without it, data lives in memory and is
  lost on restart (logged as a warning in production). Staging uses the Railway `Postgres`
  service; production needs `DATABASE_URL` before launch.
- **Guest players.** Opening today's case gives a visitor a guest player in an HttpOnly
  `callit_player` cookie (SameSite=Lax, Secure over HTTPS, about 400 days). Read-only routes never
  create players. Accounts will link to this player id.
- **One case a day, with resume.** A player gets one play per local date. Reloading
  `GET /api/cases/today` returns the same play with `progress` (wrong calls, near misses, finished,
  and the debrief once over). `date` must be a real day within one day of the server's UTC date,
  and a player cannot go back to an earlier day after playing a later one.
- **Shift streaks and stats.** `GET /api/me/stats?date=` returns played, solved, solve rate,
  average score, result label counts, last played date and the streak (`current`, `best`,
  `callOutAvailable`). A streak counts consecutive days with a finished case; one missed day per
  ISO week is covered by a free call-out, as the GDD describes.
