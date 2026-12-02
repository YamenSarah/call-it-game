# Call It

A daily clinical case game. One patient a day: read the chief complaint, spend tokens to flip
workup cards (history, exam, labs, imaging, a test), and make the call. Fewer cards and no wrong
calls score higher.

- `app/` Flutter + Flame client (web first)
- `server/` TypeScript API and game server (Express + Colyseus)
- `shared/cases/` the case bank
- `docs/` architecture and how-tos

Quick start (Node 24, Flutter 3.50):

```bash
cd app && flutter pub get && flutter build web --no-web-resources-cdn --web-content-hash && cd ..
cd server && npm ci && npm run dev    # http://localhost:8080
scripts/check.sh                      # every check; required before a PR (CI is paused)
```

Contributors and agents: read `CLAUDE.md` first.
