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
| `office/floor_a.png`, `floor_b.png` | 64x32 iso vinyl floor tiles (cream and sand, flecked, a thin seam): the floor of a hospital back room | drawn by `tool/office/workroom_props.py` (no AI) |
| `office/walls.png` | Both back walls, 544x480 | drawn by `tool/office/walls.py` (no AI) |
| `office/<furniture>.png` | The resident workroom (Dec 5, 2026): shared computer counter (`desk`), printer and fax, workstation on wheels (`wow`), locked shred bin, fridge with microwave, coffee counter, couch, row of lockers, team table (128 px canvases) | objects 36d2845a-3de8-4333-988f-de37aa81f18f, 5c202564-4df3-45ba-94a8-94d375e38a3a, 81752d59-94a0-4ec7-b6f6-dcab836044f1 (review packs; kept frames 29d77690, cbfc06b5, c906d278, b9b054a8, fadf103d, f6956e88, ae499c3a, 42e36882, 67079848), cropped and mirrored by `tool/office/workroom_props.py` |
| `office/chair.png`, `snake_plant.png` | Office chair and snake plant, kept from the first office | objects 4174eb26-3d37-4624-85e2-7c8a137c10a6, b9f91d18-fb67-4b4b-bb70-53ce7e66c674, `tool/office/props.py` |
| `office/window.png`, `clock.png`, `door.png` | Wall decor drawn flat, then sheared 2:1 onto the wall | object 58e1ed0d-a267-4b6f-9ae8-40011e87edb7, `tool/office/props.py` |
| `office/whiteboard.png`, `sanitizer.png`, `wall_phone.png` | The whiteboard with the patient list, the hand sanitizer by the door, the wall phone over the counter; sheared onto the wall | object fc33d671-1fa6-4ae1-9a5f-e91f71c66322 (kept frames 26cc70b7, 2ae28116, e7b3f790), `tool/office/workroom_props.py` |
| `office/characters/doctor_1.png` ... `doctor_6.png` + `.json` | The six doctors a player picks from to be their intern (Dec 11, 2026): sprite sheets with idle and walk in four directions, plus drink, type, read, yawn, pager, facepalm and talk. 1 short dark hair, tan, light blue scrubs (the original intern); 2 beard and glasses, deep brown skin, sage scrubs; 3 copper curls, fair, navy; 4 blonde ponytail, pink; 5 curly bun, brown skin, teal; 6 navy hijab, olive skin, burgundy | characters c01f230d-3885-42e0-ae92-8a3efc98c03c, d679ed0b-c9fd-4093-88ba-72c2c822dd01, 71b30cc1-6391-45bb-9beb-00582e978568, 14b876db-f20b-4226-8ac8-096ddc44f2e3, 49308c72-3727-4a19-b710-1f1b18b48431, 45a4080b-cc13-441b-b2a9-ce1beeb81827 (all v3, 112 px), packed by `tool/office/characters.py` |
| `avatars/doctor_N_face.png`, `doctor_N_preview.png` | The picker: a 28x28 face cut from each doctor's front view, and a strip of 88x112 frames (their `wave2` animation facing the player, then a breath) for `DoctorPreview` | same characters, cut by `tool/office/characters.py` |
| `exam/body.png` | The exam sheet's body figure (Dec 11, 2026): a plain front-view adult in grey shorts, 48x108, drawn at a whole-number scale. Its tap zones (head, neck, lungs, heart, abdomen, limbs) are written per pixel into `lib/ui/widgets/body_zones.dart` | image ab7e1c1c-e2b4-4c77-9b83-f4cc9608ceb9 (index 0, 80x128, kept as `tool/exam/body_source.png`), cropped by `tool/exam/body_zones.py` |
| `office/characters/resident.png`, `nurse.png` + `.json` | Visitors in the opening scenes: the senior resident and the night nurse (idle, walk, talk) | characters c857c644-d2ff-48d7-9ee1-73d7da398865 and 8b73dbae-38a0-4e97-bd79-82cc43c5c28d |
| `../maps/intern_office.tmj` | The room as a Tiled map: floor, furniture, wall decor and named spots | by hand in Tiled |
| `ui/title_hospital.png` | Title screen key art: the hospital at night, 300x224, shown at whole multiples | image a993e67a-e867-4ca3-9734-87705a29e95b |
| `bedside/ward_room.png` | Ward with an empty bed, 192x144 | 510ab29b-4aa5-404d-ac83-fec7273549d7 |
| `bedside/patients/*.png` | 13 patients, 66x72 patches drawn at (64,24) | aabfd24d (pat_4), 5e5f8559, 52304aa4, 6a668e55, 2c0fa41e; Dec 5, 2026: f428153e (man_beard), a7d0c70b (man_glasses), 2585507f (older_man_bald), 9e9556b4 (older_woman_glasses), fbda29da (woman_curly), 1cd8cc7c (woman_hijab), b8eb8ac0 (woman_ponytail), 223cff12 (young_man_curly) |
| `icons/*.png` | 16x16 bubble icons (symptoms, cards, moods) | object a5b2ce3e-0a48-49c9-affb-6518442e6482 |
| `icons/*.png` (UI set: `coffee`, `pager`, `trophy`, `flame`, `gear`, `token`, `heart_full`, ...) | 16x16 icons for the UI kit and the office scene bubbles; the kit gallery shows them all | object 90c0835a-54dd-4297-bbe7-8e4f13cd6f34 |

The ward room is the style reference `pat_4` with its patient inpainted away, and each patient
was inpainted back into that same room, then cut to the patch where it differs from the empty
room. That is why the patches line up to the pixel and why the patient sprite must not move:
its transparent pixels rely on the room underneath.

### How the office is built

**What the room is.** Since Dec 5, 2026 the office is a real intern and resident workroom, after
Yamen found the first one (parquet, round rug, bookshelf with a skeleton) more home study than
hospital. It follows what residents describe and what hospitals show of their team rooms: a
small room with several shared computers on one long counter, a printer that is also the fax,
a workstation on wheels parked for rounds, the patient list on a whiteboard, lockers for coats
and bags, a fridge and microwave, a coffee maker, a worn couch, a locked shred bin and hand
sanitizer by the door, and vinyl tile on the floor. Sources: Student Doctor Network threads
on resident rooms (a small room with 6 computers, a mini fridge and a coat rack), a Residency
Advisor guide (patient lists taped to the wall, empty coffee cups, a broken chair), and
workroom and call room pages from UTHSC, Vanderbilt, Penn, Jefferson and Pitt. Keep new props
in that spirit: things a resident would actually find there.

PixelLab draws furniture as if it stands against the right-hand wall; a piece against the
left-hand wall is mirrored (`tool/office/workroom_props.py`), or flipped in Tiled (Flip
Horizontally): the game and `render_map.py` both honour Tiled's flip bit on an object's gid.

Since Dec 11, 2026 the layout is Yamen's own, made in Tiled (how-to: project files
`office/tiled-guide.md`): a team table in the middle (`desk`), couch, printer cart and
whiteboard on the left wall, coffee counter, fridge and microwave on the right. The lockers,
shred bin, sanitizer, workstation on wheels and computer counter are out of the map (their
images are still in the tileset). A piece's `col`, `row`, `cols`, `rows` must match the tiles
its art covers, since depth and blocking come from them, not from where the image sits. The
`OfficeSpot` names are older than the room (`rug` is the open middle behind the table, `desk`
the front of the table, `papers` the printer, `cabinet` the whiteboard corner, `locker` the
fridge, `board` the whiteboard, `bookshelf` beside the couch), so scripts did not change.

The office is a Tiled map, drawn the way a 2D RPG draws a room (Dec 2, 2026, after Yamen saw the
intern clip through furniture). `app/assets/maps/intern_office.tmj` is an isometric map of 8x8
tiles, 64x32 each, and it is the only place the layout lives. Open it in
[Tiled](https://www.mapeditor.org) to move things. Its layers:

| Layer | What | Notes |
| --- | --- | --- |
| `walls` | image layer | `walls.png`, offset so it lines up with the floor |
| `floor` | tile layer | the two parquet tiles in a checkerboard |
| `wall_decor` | tile objects | window, board, clock, door; drawn over the walls, under everything else |
| `furniture` | tile objects | each has `col`, `row`, `cols`, `rows` (the tiles it stands on) and `flat` (true for a rug; the workroom has none). The object's position is where the image's bottom centre goes, so nudge it in Tiled until it sits right |
| `spots` | points | named places to stand, with `facing` (`southEast`, `southWest`, `northWest`, `northEast`) |

Map properties `canvasWidth`, `canvasHeight`, `canvasOffsetX` and `canvasOffsetY` place the map
on the 544x480 scene canvas. `OfficeMap.fromTiled` reads the file; `OfficeGrid` holds the same
numbers for the camera and a test checks they agree.

**Depth.** Everything standing on the floor is sorted by the tiles it stands on, not by a screen
position (`IsoDepth`): A is in front of B when A starts past B's far edge along either floor
axis. A character is a small box around their feet that moves smoothly between tiles, and the
whole room is re-sorted as they walk. This is what stops a wide desk or a tall cabinet from
popping in front of someone standing in front of it. Furniture blocks its tiles, so nobody ever
stands inside a footprint; keep footprints honest and the sort is always right.

**The screenshot rig.** `tool/office/render_map.py` renders the map to a PNG with the same rules,
no Flutter needed:

```bash
python3 tool/office/render_map.py app/assets/maps/intern_office.tmj out.png --scale 2
#   --grid                         tile numbers, footprints in red, spots
#   --cast intern@desk,resident@visitor   stand characters on spots
#   --walk intern                  someone on every free tile: the depth check
```

Change the room: edit the map in Tiled, run the rig and look, then update the goldens
(`flutter test --tags golden --update-goldens`) and look at
`test/office/goldens/office_scene.png`. New furniture: `create_1_direction_object` (128 px,
office palette, several per sheet), add it to `tool/office/props.py`, add it to the `props`
tileset in Tiled and place it. Changing the grid numbers means re-running `tool/office/walls.py`.

The room is a stage, not a control surface: nothing in it is tappable, and the player plays
through the Flutter UI around it (Yamen, Dec 2, 2026).

### Office characters and scenes

Characters stand on a tile, face one of four grid directions (`Facing`) and walk tile by tile
around the furniture (`OfficeMap.findPath`: shortest way, straight runs before turns), like a
tile-based RPG. They never cut across tiles. Walking speed is 2.4 tiles a second and the walk
cycle is timed to it, so feet do not slide.

The idle is not a generated animation. PixelLab's idles sway and bounce too much for someone
standing in a room all day (Yamen, Dec 2, 2026), so `tool/office/characters.py` makes it from the
standing frame: a slow breath, the body above the waist sinking one pixel and coming back.

A scene is a list of `SceneStep`s (`Enter`, `WalkTo`, `Face`, `Say`, `Sign`, `Emote`, `Act`,
`Pause`, `Leave`) that the `SceneDirector` plays in order. Scripts are plain data and name
`OfficeSpot`s, which the map resolves, so moving furniture in Tiled never means editing a script:

- `IntroScenario` holds the eleven opening scenes. One plays per app launch, picked by the
  calendar day; Settings has "Play the next scene". Each retells a situation residents report
  again and again or that studies measure; never invent one. They joke about the job, never about
  patients, and nurses only ever help. New scenes are written as text with sources first and
  reviewed for humour and for sense before they go in (the Dec 5, 2026 rewrite, sources in the
  project files at `office/scenarios-real.md`).
- `IdleActivity` holds what the intern does afterwards, picked at random forever.

Rules for writing a script (the tests in `test/office/office_models_test.dart` check them):
an `Emote` is replaced by the same actor's next bubble, so put a `Pause` between an emote and
that actor's `Say`; visitors `Enter` at the door and `Leave` before the end; every `Act` pose
must be drawn for the way the actor faces then (the custom poses exist in one or two directions
only, so the intern turns to the room before a yawn, a facepalm or a read); spoken lines are at
most 48 characters.

New character or animation:

1. `create_character` (v3, size 112, the description style of the existing three) and
   `animate_character` (template `walking`, or a v3 custom action with `frame_count: 6`).
   Size 112 gives a figure about 103 px tall, which fits a 140 px door; 144 was too tall.
2. Download the ZIP from `https://api.pixellab.ai/mcp/characters/<id>/download` into
   `<dir>/<name>/`, then `python3 tool/office/characters.py <dir> [name ...]` writes the sheet and
   its JSON (cell size, feet point, head line, a row per pose and direction). For a doctor it
   also cuts the picker face and the preview strip, which need a `wave` (or retake `wave2`)
   animation facing south, 8 frames.
3. Add the actor to `Actor` and the pose name to `Pose`.

### Sound

Effects and music come from PixelLab too (`create_sound_effect`, `create_music`) and are turned
into small MP3s in `app/assets/audio/` by `tool/audio/convert.sh` (silence trimmed, levels
matched). `Sfx` lists the effects with a volume each; `SoundPlayer` plays them
(`AudioSoundPlayer` on `package:audioplayers`, silent in tests). Sound effects and music each
have a toggle in Settings, on by default; browsers stay silent until the first tap anyway.

| File | Plays when | PixelLab id |
| --- | --- | --- |
| `tap.mp3` | any button or tab | 51ab2204-9987-4d76-b841-44af6d9e9776 |
| `card_flip.mp3` | a workup card is played | c54b1a19-fdf3-45c2-a741-a3662349eb75 |
| `sheet.mp3` | a sheet opens | 38103e39-fe1e-435d-b83f-f93ea4c3d5dd |
| `correct.mp3`, `wrong.mp3`, `near_miss.mp3` | the server judges a call | 5eac1080-834a-4163-a1ac-a516c0dfb2cb, bf280cff-ef08-467d-b69d-6c68e7b4c2d3, 40bfd940-634e-485b-9524-1e2f73a1c84a |
| `start_shift.mp3` | Start shift | 3b1ba753-c32e-4676-a334-4bd0ba163f35 |
| `pager.mp3`, `talk.mp3` | a page or a spoken line in an office scene (a mumble, never words) | 538e942b-d55c-416f-b802-ec7a52b320fa, ba1b960f-7353-4be3-9fa4-35fbeda30e4c |
| `office_night.mp3` | office music, looping | song 40b40284-9259-46e9-9130-899aed83f57f |

### Adding a patient look

1. `inpaint_image` on the ward room download URL with the mask `x 64, y 24, w 66, h 72` and a
   description that follows the patient rules.
2. Keep only the pixels that differ from `ward_room.png` inside that box (alpha 0 elsewhere) and
   save the 66x72 PNG to `bedside/patients/<name>.png`.
3. Add it to `PatientLook`, run `flutter test --tags golden --update-goldens`, and check the new
   golden in `test/bedside/goldens/`.

### Which patient a case shows

`CaseView.patient` names a look (`older_woman`, `older_woman_glasses`, `young_woman`, `woman_bob`,
`woman_curly`, `woman_hijab`, `woman_ponytail`, `older_man`, `older_man_bald`, `man_dark_hair`,
`man_beard`, `man_glasses`, `young_man_curly`). Without it the app picks one that fits the age and sex in the chief complaint
("62-year-old man ..."), else a stable pick from the case id. `CaseView.symptoms` is an optional
list of bubble icons (`heart`, `lungs`, `stomach`, `fever`, `brain`, `headache`, `blood`, `bone`,
`eye`, `kidney`, `dizzy`, `rash`, `throat`, `pill`); unknown names are ignored. Cases and the
case schema set them as `patientLook` and `symptoms` (`server/src/cases/caseSchema.ts`, which
must list the same names as `PatientLook` and `SymptomIcon`).

Approved constants (Dec 1, 2026):

- Tool: PixelLab (Artisan plan).
- Office: 64x32 isometric tiles on an 8x8 floor, 176 px walls, canvas 544x480, characters about
  103 px tall on 112 px PixelLab canvases (doubled on Dec 2, 2026 for sharper sprites; before
  that 32x16 tiles and 72 px characters).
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
