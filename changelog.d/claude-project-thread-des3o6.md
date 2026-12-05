### Fixed

- **No sound on the web build.** Every effect and the office music were silent on staging. The
  release build (`--web-content-hash`) renames each asset to `tap.<hash>.mp3`, but audioplayers
  on the web requested the unhashed `assets/assets/audio/tap.mp3`, and the server answered with
  the HTML shell, which the browser could not decode. Sounds now get their URL from the engine's
  asset manager (`app/lib/audio/sound_source*.dart`), which knows the hashed names.
- **Missing files no longer get the HTML shell.** The server's single-page fallback now skips
  `/assets/` and any path ending in a file name, so a missing file is a 404 and shows up in the
  browser console instead of failing silently (`server/src/http/spaRoute.ts`).
