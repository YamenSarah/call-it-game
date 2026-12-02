### Changed

- **The office is built from tiles and props.** The Intern office was one painted picture; it is
  now an 8x8 floor of 32x16 isometric parquet tiles, two walls, and 14 separate pieces
  (desk and PC, chair, filing cabinet, locker, plants, rug, window, league board, clock, door).
  Furniture is depth-sorted with the intern, so the intern walks behind the desk and in front of
  it. The room is smaller in tiles, so the intern is about 1.5x bigger relative to it.
- **The office is a stage you watch, and you play through the UI.** Props are no longer
  tappable. Today's case, League, Stats, How to play and Settings are a card and a tab bar under
  the room.
- **Characters walk the grid.** The intern is a new 72 px sprite with walk and idle animations
  in four directions and walks tile by tile around the furniture, like a tile-based RPG, instead
  of sliding in a straight line.
- **The case screens use the new UI kit.** Hearts and tokens are meters in the header, findings
  build up on a paper chart, the workup cards, call box, feedback and debrief are restyled.
  Scores, vitals and counts use a plain typeface so a 5 never reads as an S.

### Added

- **Splash screen and title menu.** The game opens on the logo, then a title screen with the
  hospital at night and Start shift, How to play and Settings.
- **Four opening scenes in the office.** One short scene plays when you walk in, picked by the
  day: the pager that never stops (3:02 a.m.), pre-rounds with the senior resident (6:40 a.m.),
  the empty coffee pot and the night nurse (2:15 p.m.), and the expired password (11:48 p.m.).
  Skip is always there, and Settings has "Play the next scene".
- **The intern keeps busy.** After the scene the intern loops at random through ten activities:
  charting, coffee, case files, the league board, the window, watering the plant, the locker, a
  stretch, a pager check and pacing.
- **Stats sheet.** Streak, cases played, solve rate, average score and how cases went, from
  `GET /api/me/stats`. The streak also shows in the office header.
- **Settings with reduced motion.** Skips the office scenes and keeps the room still; saved on
  the device (`shared_preferences`).
- **How to play and League sheets.** League says it is opening soon.
- **UI kit** in `app/lib/ui/` (`docs/ui-kit.md`): palette and spacing tokens, Pixelify Sans and
  Nunito, panels, buttons, chips, icons, meters, tab bar, sheets, toasts and toggles, with a
  gallery golden (`test/ui/goldens/ui_kit.png`). 49 new 16x16 icons.
