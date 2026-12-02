### Changed

- **The office is built from tiles and props.** The Intern office was one painted picture; it is
  now an 8x8 floor of isometric parquet tiles, two walls, and 14 separate pieces
  (desk and PC, chair, filing cabinet, locker, plants, rug, window, league board, clock, door).
  Furniture is depth-sorted with the intern, so the intern walks behind the desk and in front of
  it. The room is smaller in tiles, so the intern is about 1.5x bigger relative to it.
- **The office is a stage you watch, and you play through the UI.** Props are no longer
  tappable. Today's case, League, Stats, How to play and Settings are a card and a tab bar under
  the room.
- **Characters walk the grid.** The intern is a new sprite with walk and idle animations
  in four directions and walks tile by tile around the furniture, like a tile-based RPG, instead
  of sliding in a straight line.
- **The case screens use the new UI kit.** Hearts and tokens are meters in the header, findings
  build up on a paper chart, the workup cards, call box, feedback and debrief are restyled.
  Scores, vitals and counts use a plain typeface so a 5 never reads as an S.

- **The office is a Tiled map at double resolution.** The room is now
  `app/assets/maps/intern_office.tmj` (8x8 tiles of 64x32, canvas 544x480), edited in Tiled and
  loaded by `OfficeMap.fromTiled`; `OfficeLayout` is gone. All office art was redrawn at twice
  the size (furniture on 128 px canvases, characters about 103 px tall), with a bookshelf added
  and the desk moved to the right wall where it is not hidden.
- **Depth sorting like a 2D RPG.** Furniture and characters are ordered by the floor tiles they
  stand on (`IsoDepth`) instead of one screen point each, and re-sorted as someone walks. This
  fixes characters clipping in front of and behind furniture as they moved.
- **A calmer idle.** The standing animation is a slow one-pixel breath made from the standing
  frame, replacing the generated idle that swayed too much.
- **A more readable game font.** Jersey (10, 15 and 20) replaces Pixelify Sans for titles,
  buttons, labels and office bubbles, used only at its native pixel sizes.
- **Desktop layout.** On a wide window the office and a 440 px controls panel sit side by side,
  centred, with the scene banner in the panel. On large windows the whole UI is drawn 1.5x or 2x
  larger (`UiScale`), so buttons are no longer phone-sized on a desktop.
- **Settings are stored by key.** `SettingsRepository` is now `load(Setting)` / `save(Setting)`.

### Added

- **Sound.** Effects for buttons, cards, sheets, correct, wrong and near-miss calls, Start
  shift, pages and spoken lines in the office (a mumble, never words), and quiet looping office
  music. Sound effects and Music each have a toggle in Settings, on by default and saved on the
  device. New dependency: `audioplayers`.
- **Six more opening scenes, ten in all.** Discharge by noon, Sign-out, Outside records (the
  fax), Noon conference, Post-call and Notes. They were written as text and reviewed for humour
  and for sense before going in. Fixed on the way: an emote straight before the same character's
  line never showed (Coffee, One last note), and a visitor a script forgot now walks out.
- **A screenshot rig for the office.** `tool/office/render_map.py` renders the Tiled map to a
  PNG without Flutter, with options to show the grid, stand characters on spots, or put someone
  on every free tile to check depth.

- **Splash screen and title menu.** The game opens on the logo, then a title screen with the
  hospital at night and Start shift, How to play and Settings.
- **Opening scenes in the office.** One short scene plays when you walk in, picked by the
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
- **UI kit** in `app/lib/ui/` (`docs/ui-kit.md`): palette and spacing tokens, the type scale, panels, buttons, chips, icons, meters, tab bar, sheets, toasts and toggles, with a
  gallery golden (`test/ui/goldens/ui_kit.png`). 49 new 16x16 icons.
