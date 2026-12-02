# Art

Art style was locked on Dec 2, 2026 (Yamen picked from the samples page,
https://claude.ai/artifact/9CXgeZDkUnGCmPnDcx9rzQ): **office = style A, cozy warm isometric;
bedside = style B, clean clinical warmed, patient option 4.** The full rules and palettes are in
the project files at `art/STYLE.md`; the short version is below.

## Patient rules

Players should solve the case without feeling bad for the patient.

- Patients are calm adults sitting upright, hands on the blanket, simple faces (dot eyes, small
  neutral mouth). No sweat, grimace, wrinkles or pain poses, normal skin tone, no chibi
  proportions.
- Symptoms are shown by icon bubbles over the patient (`SymptomBubbles`, from
  `CaseView.symptoms`) and by the test cards, never by the body or face. Reactions (talking,
  worried, relieved) are the `MoodBubble` beside the head; the sprite never changes.

## What is in the app

| File (`app/assets/images/`) | What | PixelLab job |
| --- | --- | --- |
| `office/floor_a.png`, `floor_b.png` | 32x32 iso parquet tile (top vertex at 16,12) and its mirror | iso tile f78183ba-260b-4454-8264-42b3a5b1d710, recoloured by `tool/office/floor_tiles.py` |
| `office/walls.png` | Both back walls, 272x240 | drawn by `tool/office/walls.py` (no AI) |
| `office/<furniture>.png` | Desk, chair, filing cabinet, locker, plants, bin, rug, papers, coffee table | object f8b0c221-433a-48b8-a4b1-1a10c37a9bde, cropped by `tool/office/props.py` |
| `office/window.png`, `board.png`, `clock.png`, `door.png` | Wall decor drawn flat, then sheared 2:1 onto the wall | object c2898dd8-56b0-419a-a477-5fdfe0b989c7, `tool/office/props.py` |
| `office/characters/intern.png` + `.json` | The player's intern: sprite sheet, 92 px cells, figure about 64 px tall. Idle and walk in four directions, plus drink, type, read, yawn, pager, facepalm and talk | character 275c71fd-ff83-4a05-9df0-a9cc648e11ab, packed by `tool/office/characters.py` |
| `office/characters/resident.png`, `nurse.png` + `.json` | Visitors in the opening scenes: the senior resident and the night nurse (idle, walk, talk) | characters 227fd475-6c73-412d-a450-79b45f8ef8cc and febd688f-322d-4c3a-9157-6f265126b4f2 |
| `ui/title_hospital.png` | Title screen key art: the hospital at night, 300x224, shown at whole multiples | image a993e67a-e867-4ca3-9734-87705a29e95b |
| `bedside/ward_room.png` | Ward with an empty bed, 192x144 | 510ab29b-4aa5-404d-ac83-fec7273549d7 |
| `bedside/patients/*.png` | 5 patients, 66x72 patches drawn at (64,24) | aabfd24d (pat_4), 5e5f8559, 52304aa4, 6a668e55, 2c0fa41e |
| `icons/*.png` | 16x16 bubble icons (symptoms, cards, moods) | object a5b2ce3e-0a48-49c9-affb-6518442e6482 |
| `icons/*.png` (UI set: `coffee`, `pager`, `trophy`, `flame`, `gear`, `token`, `heart_full`, ...) | 16x16 icons for the UI kit and the office scene bubbles; the kit gallery shows them all | object 90c0835a-54dd-4297-bbe7-8e4f13cd6f34 |

The ward room is the style reference `pat_4` with its patient inpainted away, and each patient
was inpainted back into that same room, then cut to the patch where it differs from the empty
room. That is why the patches line up to the pixel and why the patient sprite must not move:
its transparent pixels rely on the room underneath.

### How the office is built

The office is assembled in Flame, not painted as one picture (Dec 2, 2026, after Yamen's
feedback). `OfficeGrid` is an 8x8 floor of 32x16 iso tiles with 88 px walls on a 272x240 canvas;
the room is kept small in tiles so the intern (about 27x68 px) reads at a good size.
`OfficeLayout` lists every piece: floor pieces sit on a tile footprint and are depth-sorted with
the intern by their front corner, so the intern walks behind the desk and in front of it; wall
pieces sit at an even pixel distance along a wall so their 2:1 steps match it.

The room is a stage, not a control surface: nothing in it is tappable, and the player plays
through the Flutter UI around it (Yamen, Dec 2, 2026). See "Office characters and scenes" below.

To change the room: move pieces in `OfficeLayout`, re-run the golden
(`flutter test --tags golden --update-goldens`) and look at `test/office/goldens/office_scene.png`.
New furniture: generate it with `create_1_direction_object` (64 px, office palette), add it to
`tool/office/props.py`, and add a piece. Changing the grid numbers means re-running
`tool/office/walls.py`.

### Office characters and scenes

Characters stand on a tile, face one of four grid directions (`Facing`) and walk tile by tile
around the furniture (`OfficeMap.findPath`: shortest way, straight runs before turns), like a
tile-based RPG. They never cut across tiles. Walking speed is 2.4 tiles a second and the walk
cycle is timed to it, so feet do not slide.

A scene is a list of `SceneStep`s (`Enter`, `WalkTo`, `Face`, `Say`, `Sign`, `Emote`, `Act`,
`Pause`, `Leave`) that the `SceneDirector` plays in order. Scripts are plain data:

- `IntroScenario` holds the four opening scenes (pager at 3:02 a.m., pre-rounds, coffee, the
  password prompt). One plays per app launch, picked by the calendar day; Settings has "Play the
  next scene". They joke about the job, never about patients.
- `IdleActivity` holds what the intern does afterwards, picked at random forever (charting,
  coffee, case files, the league board, the window, the plant, the locker, a stretch, a pager
  check, pacing).
- `OfficeSpot` names the tiles they stand on, so moving furniture is a one-line change.

`test/office/office_models_test.dart` checks every script: tiles are free, furniture and icons
exist, speech fits a bubble, and nobody acts before they enter.

New character or animation:

1. `create_character` (v3, size 72, 4 directions, the office style image) and
   `animate_character` (template `walking`, `breathing-idle`, or a v3 custom action).
2. Download the ZIP from `https://api.pixellab.ai/mcp/characters/<id>/download` into
   `<dir>/<name>/`, then `python3 tool/office/characters.py <dir>` writes the sheet and its JSON
   (cell size, feet point, a row per pose and direction).
3. Add the actor to `Actor` and the pose name to `Pose`. A pose a sheet lacks falls back to idle.

### Adding a patient look

1. `inpaint_image` on the ward room download URL with the mask `x 64, y 24, w 66, h 72` and a
   description that follows the patient rules.
2. Keep only the pixels that differ from `ward_room.png` inside that box (alpha 0 elsewhere) and
   save the 66x72 PNG to `bedside/patients/<name>.png`.
3. Add it to `PatientLook`, run `flutter test --tags golden --update-goldens`, and check the new
   golden in `test/bedside/goldens/`.

### Which patient a case shows

`CaseView.patient` names a look (`older_woman`, `man_dark_hair`, `young_woman`, `older_man`,
`woman_bob`). Without it the app picks one that fits the age and sex in the chief complaint
("62-year-old man ..."), else a stable pick from the case id. `CaseView.symptoms` is an optional
list of bubble icons (`heart`, `lungs`, `stomach`, `fever`, `brain`, `headache`, `blood`, `bone`,
`eye`, `kidney`, `dizzy`, `rash`, `throat`, `pill`); unknown names are ignored. Cases and the
case schema set them as `patientLook` and `symptoms` (`server/src/cases/caseSchema.ts`, which
must list the same names as `PatientLook` and `SymptomIcon`).

Approved constants (Dec 1, 2026):

- Tool: PixelLab (Artisan plan).
- Office: 32x16 isometric tiles on an 8x8 floor, 88px walls, canvas 272x240, characters about
  27x64 on 72 px PixelLab canvases (changed Dec 2, 2026; first approved as 384x416 and 16x30).
- Bedside: a 192x144 scene shown at 2x (`BedsideGame.logicalWidth/Height`), letterboxed by
  `CameraComponent.withFixedResolution`.

Getting art into the app:

- Put images under `app/assets/images/<scene>/` and declare the folder in `pubspec.yaml`.
- Load sprites in a component's `onLoad` with `game.images` / `Sprite.load`; never in `update`.
- Pixel art: set `paint.filterQuality = FilterQuality.none` (or `Paint()..isAntiAlias = false`) so
  scaling stays crisp, and keep positions on whole logical pixels.
- Mood changes come from `CaseState.mood`; a patient sprite sheet needs one animation per
  `PatientMood` value.

PixelLab note: `https://api.pixellab.ai/mcp/...` download URLs work from the cloud containers.
Other PixelLab CDN URLs may be refused by the proxy; export through the MCP tools instead.
