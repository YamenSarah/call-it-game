### Added

- **Career rank and XP.** Every finished case adds its score as XP, and XP climbs the GDD's
  career ladder: MS3 (0), Intern (1,000), Resident (3,000), Senior Resident (6,000), Chief
  Resident (10,000), Attending (16,000) and Department Head (25,000). The server counts it
  (`server/src/plays/career.ts`); `GET /api/me/stats` returns `career` (`xp`, `rank`, `next`) and
  every debrief returns `xpGained`, `career` and `rankUp`. The office's rank chip shows the real
  rank instead of a fixed "Intern", the stats sheet opens with rank, XP and an XP bar, and the
  debrief shows the XP the case earned and a "Promoted" card on a rank-up. New players start at
  MS3. New UI kit meter: `XpMeter`.
