### Added

- **Career rank and XP.** Every finished case adds its score as XP, and XP climbs the GDD's
  career ladder: MS3 (0), Intern (1,000), Resident (3,000), Senior Resident (6,000), Chief
  Resident (10,000), Attending (16,000) and Department Head (25,000). The server counts it
  (`server/src/plays/career.ts`); `GET /api/me/stats` returns `career` (`xp`, `rank`, `next`) and
  every debrief returns `xpGained`, `career` and `rankUp`. The office's rank chip shows the real
  rank instead of a fixed "Intern", the stats sheet opens with rank, XP and an XP bar, and the
  debrief shows the XP the case earned and a "Promoted" card on a rank-up. New players start at
  MS3. New UI kit meter: `XpMeter`.
- **Locker: specialty stamps and achievements.** A new Locker tab in the office holds a stamp
  card of 12 specialties (solve a case in one to stamp it) and nine achievements with progress
  bars: First shift, Clean call, Full week, Steady hands, Sharp eye, Zebra hunter, Month of
  shifts, Stamp collector and Hundred cases. The server counts both (`server/src/plays/locker.ts`)
  and returns them as `locker` in `GET /api/me/stats`; each debrief adds `locker` with the case's
  stamp (and whether it is new) and any achievements it unlocked, shown under the XP card. Case
  `specialty` values map to stamps in `stampOfSpecialty`, and a test fails if a case uses an
  unmapped specialty.

- **First-shift tour.** A new player gets five short, skippable pages after their first opening
  scene: one patient a day, rank and XP (with their own rank), the shift streak and call-out, the
  locker, and leagues. It shows once (`tour_seen` on the device) and comes back from How to play
  ("Ranks, streaks and the locker").

- **"Next patient in 7h 12m" on the Today card.** Once today's case is done, the card counts
  down to the player's local midnight, and an office left open loads the new case and fresh
  stats by itself when it arrives.

- **Zebra Friday.** Undated rare (zebra) cases now rotate in only on Fridays, a different one each
  week, and the other days serve common cases. A zebra played on a Friday has 3 tokens instead of
  5 and its score (and XP) counts 1.5x; the result label still reads the raw score. The case view
  carries `variant: "zebraFriday"`, the Today card and bedside header say so, the share text adds
  "🦓 Zebra Friday", and How to play explains it.

### Changed

- **The share grid sits right under the result on the debrief,** above the new XP and locker
  cards, so sharing stays in view on small phones.

### Fixed

- **A reload no longer restarts today's case.** The app now reads the progress the server saves:
  flipped cards stay flipped, lost hearts and near misses stay counted, and a finished case opens
  on its debrief (with the share grid) instead of showing as New and refusing every call.
- **A reload can't take back a flipped card.** Each flip is recorded as it happens
  (`POST /api/plays/:playId/flip`, new `cards` column on `plays`, migration 3) and the score
  counts every card the server saw flipped, so flipping all five, reloading and calling it with
  none no longer scores 110. `progress` in `GET /api/cases/today` now includes `flipped`.
