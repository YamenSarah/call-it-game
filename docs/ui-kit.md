# UI kit

Every screen is built from the kit in `app/lib/ui/`. It gives the game one look: warm pixel
panels over a night background, the same honey wood, cream, sage and teal as the art
(`docs/art.md`). The player acts through this UI; the Flame scenes are there to be watched.

See it all on one page: `test/ui/goldens/ui_kit.png` is a golden of `UiKitPage`
(`lib/ui/gallery/ui_kit_page.dart`). When you add or change a component, add it to the gallery
and update that golden.

## Tokens (`tokens.dart`, `text_styles.dart`, `theme.dart`)

- `Palette`: every colour. Feature code never writes a hex value.
- `Space`: the spacing steps (`xs` to `xl`). `kPixel` (2) is the size of one drawn pixel: borders,
  bevels and shadows are whole multiples of it. `kMaxContentWidth` (480) caps a column.
- `GameText`: the type scale. Bundled fonts (OFL, `assets/fonts/`):
  - Jersey for the game's voice: `logo`, `title`, `heading`, `button`, `label`. It is a pixel
    face drawn once per size (Jersey 10, 15, 20), and each family is only used at a whole
    multiple of its own size, which keeps it sharp and easy to read. It replaced Pixelify Sans
    on Dec 2, 2026 (hard to read small). Do not set other font sizes on these styles.
  - Nunito for anything a clinician reads: `body`, `bodyLarge`, `bodySmall`. Complaints,
    findings and pearls are never in a pixel face.
  - `number` and `numberSmall` are Nunito too, with tabular figures. Scores, counts, streaks,
    vitals and clock times use them.
  - Colour comes from the extension: `.onPaper`, `.onPaperSoft`, `.onNight`, `.onNightSoft`.
- `buildTheme()` is the app theme; `fadeRoute` is the page transition.
- `UiScale` (in `MaterialApp.builder`) draws the whole app 1.5x or 2x larger on big desktop
  windows, so screens are designed once, for a phone and a small laptop. A wide screen puts its
  scene and a 440 px panel side by side and centres the pair (`OfficePage`).
- Controls make their own sound: `PixelButton` and `PixelPressable` take a `sound` (`Sfx.tap` by
  default) and `PixelSheet.show` plays the paper. See "Sound" in `docs/art.md`.

## Components (`widgets/`)

| Component | Use |
| --- | --- |
| `PixelPanel` / `PixelBoxPainter` | The box everything sits in. Styles: `paper`, `paperInset`, `night`, `wood`, `sage`, `warning`, `danger` |
| `PixelButton` | `primary` (one per screen), `secondary`, `quiet`; `icon`, `expand`, `compact`. Presses down, works with keyboard focus. `PixelIconButton` for icon-only actions (needs a `tooltip`, which is also its screen reader label) |
| `PixelPressable` | What makes a kit widget a control: tap, Tab focus, Enter or Space, focus ring. Build any new tappable widget on it, never on a bare `GestureDetector` |
| `PixelChip` | A small labelled tag with an optional value: rank, vitals, streak |
| `PixelIcon` | A 16x16 icon from `assets/images/icons/` by name, drawn at a whole-number scale |
| `HeartMeter`, `TokenMeter`, `ClockMeter` | Hearts, tokens (flip mode) and workup minutes left (pick mode) in the case header |
| `OrderOption` | One orderable item in a list (a question, a lab): label, minutes, and its `OrderStatus` (`open`, `selected`, `ordered` with its result, `tooLong`) |
| `OrderTile` | The same as a square tile with an icon, for grids of scans and bedside tests |
| `BodyMap` | The exam's pixel body figure with a tag per `BodyZone` (head, neck, lungs, heart, abdomen, limbs); tap the part itself or its tag. Parts tint by `OrderStatus` (sage done, amber on hover or press, faded too long). Zones come from `tool/exam/body_zones.py` |
| `XpMeter` | Progress through the current rank, with an optional caption; `onNight` for dark panels |
| `PixelSegmented` | Equal tabs where one is chosen: the league board's Today / This week / All time |
| `PixelTabBar` | The office's bottom bar |
| `PixelSheet` | A bottom sheet with a title bar and close button: `PixelSheet.show(context, title:, icon:, builder:)` |
| `PixelToast` | A short message over the screen ("Copied") |
| `PixelToggle` | An on/off setting with a help line |
| `PulseLine` | The ECG trace: the loading indicator and the logo's underline |
| `GameLogo` | The name from `kGameName` (`docs/renaming.md`) |

## Rules

- Pixel art is drawn at whole multiples with `FilterQuality.none`.
- Respect reduced motion: check `MediaQuery.disableAnimationsOf(context)` for decorative
  animation; the in-game setting (`SettingsCubit`) stills the office.
- Widget tests of a screen with a `PulseLine` showing pump for a set time; `pumpAndSettle` never
  returns while it animates.
- Goldens that show icons pass `images: true` to `pumpWithBloc`, which decodes them first.
