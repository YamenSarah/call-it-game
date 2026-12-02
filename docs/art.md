# Art

Art direction is still being chosen from sample scenes in different styles; until then the app
draws coloured placeholder shapes. Don't commit final art without an approved style.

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
