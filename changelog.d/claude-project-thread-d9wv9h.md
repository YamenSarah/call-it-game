### Added

- **Leagues with invite links.** The League tab is live: a player starts a league, copies its
  invite link (`/?league=CODE`) and friends join from it, guests included, under the name they
  type. Each league has a Today, This week (from Monday) and All time board ranked by total
  score, then cases solved, then fewer cases played. Up to 10 leagues per player and 50 members
  per league; a league is deleted when its last member leaves. Opening the game from an invite
  link opens the invite in the office.
- **League API.** `GET /api/leagues`, `POST /api/leagues`, `POST /api/leagues/join`,
  `GET /api/leagues/:code` (invite preview), `GET /api/leagues/:code/board?period=day|week|all&date=`
  (members only) and `DELETE /api/leagues/:code/membership`. Migration 2 adds the `leagues` and
  `league_members` tables. Invite codes are 6 characters without 0/O/1/I/L.
- **`PixelSegmented`** in the UI kit: equal tabs with one chosen, used for the board periods.
