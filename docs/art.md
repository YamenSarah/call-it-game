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
| `office/intern_office.png` | Intern office, 384x416, no people | 5b1bb558-8d93-4966-9837-57a7b64f6fe1 |
| `office/intern.png` | The player's intern, 48x96 (feet at 24,84) | d0aa83ad-69cb-4f9c-8d41-b8b300668c79 #0 |
| `bedside/ward_room.png` | Ward with an empty bed, 192x144 | 510ab29b-4aa5-404d-ac83-fec7273549d7 |
| `bedside/patients/*.png` | 5 patients, 66x72 patches drawn at (64,24) | aabfd24d (pat_4), 5e5f8559, 52304aa4, 6a668e55, 2c0fa41e |
| `icons/*.png` | 16x16 bubble icons (symptoms, cards, moods) | object a5b2ce3e-0a48-49c9-affb-6518442e6482 |

The ward room is the style reference `pat_4` with its patient inpainted away, and each patient
was inpainted back into that same room, then cut to the patch where it differs from the empty
room. That is why the patches line up to the pixel and why the patient sprite must not move:
its transparent pixels rely on the room underneath.

Office props are tap areas over the single room image (`OfficeProp` holds their hit boxes and
where the intern stands). If the room art changes, re-measure them; `office_game_test.dart`
checks they stay on the canvas and don't overlap.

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
- Office: 32x16 isometric tiles, 88px walls, characters about 16x30, canvas 384x416.
- Bedside: a 192x144 scene shown at 2x (`BedsideGame.logicalWidth/Height`), letterboxed by
  `CameraComponent.withFixedResolution`.

Getting art into the app:

- Put images under `app/assets/images/<scene>/` and declare the folder in `pubspec.yaml`.
- Load sprites in a component's `onLoad` with `game.images` / `Sprite.load`; never in `update`.
- Pixel art: set `paint.filterQuality = FilterQuality.none` (or `Paint()..isAntiAlias = false`) so
  scaling stays crisp, and keep positions on whole logical pixels.
- Mood changes come from `CaseState.mood`; a patient sprite sheet needs one animation per
  `PatientMood` value.

PixelLab note: this cloud environment can't download PixelLab CDN URLs (the proxy refuses them).
Export through the PixelLab MCP tools or have a person download the files.
