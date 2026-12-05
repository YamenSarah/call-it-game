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

### Changed

- **The share grid sits right under the result on the debrief,** above the new XP and locker
  cards, so sharing stays in view on small phones.
