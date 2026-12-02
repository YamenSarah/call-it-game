# Renaming the game

"Call It" is a working name. Changing it touches only these places:

1. `app/lib/app/brand.dart`: `kGameName`. Every Dart use reads this constant.
2. `app/web/index.html`: `<title>`, the description meta tag, and `apple-mobile-web-app-title`.
3. `app/web/manifest.json`: `name`, `short_name`, `description`.
4. `README.md` and `CLAUDE.md` headings.
5. The Railway service and domain, when there is a real domain.

Package names (`app`, `call-it-server`) and the repository name are internal and can stay.
Check with `grep -rn "Call It" --exclude-dir=node_modules --exclude-dir=build .` afterwards.
