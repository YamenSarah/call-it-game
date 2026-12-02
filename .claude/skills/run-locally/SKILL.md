---
name: run-locally
description: Start Call It locally (server plus Flutter web build), look at it in a headless browser, and debug startup problems. Use before running, screenshotting or manually testing the app.
---

# Run Call It locally

Needs Node 24 and Flutter 3.50.1 on PATH. In a fresh cloud container Flutter may be missing:
download `flutter_linux_3.50.1-stable.tar.xz` from
`https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/` into `/opt` and add
`/opt/flutter/bin` to PATH (warnings about running as root are harmless).

## One port, like production

```bash
cd app && flutter pub get && flutter build web --no-web-resources-cdn --web-content-hash && cd ..
cd server && npm ci && PORT=8080 npm run dev
# http://localhost:8080  (API under /api, health at /health)
```

The server serves `app/build/web` when it exists, so rebuild the web app after Dart changes.

## Faster Dart iteration

```bash
cd server && npm run dev                                  # API on :8080
cd app && flutter run -d web-server --web-port 5000 \
  --dart-define=API_BASE_URL=http://localhost:8080/
```

## Looking at it

Playwright and Chromium are preinstalled in cloud containers. Open the page, wait for
`flt-glass-pane` or a couple of seconds for Flutter to boot, and screenshot at the viewport you
care about (the five in `app/test/helpers/viewports.dart`). Flutter web draws to a canvas, so
check what you see in the screenshot rather than querying DOM text.

## Problems

- `No playable cases`: `CASES_DIR` points somewhere without approved cases.
- Blank page: `app/build/web` is stale or missing; rebuild. Check the browser console.
- `EADDRINUSE`: another server is on the port; pick another `PORT`.
- Blank page in a cloud container with `ERR_TUNNEL_CONNECTION_FAILED` in the console: the build
  is loading CanvasKit from Google's CDN, which the proxy blocks. Build with
  `--no-web-resources-cdn` as above.
