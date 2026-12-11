### Added

- **Pick your doctor on the first visit.** After Start shift, a new player chooses who stands in
  for them in the office from six doctors (three men, three women, told apart by skin, hair,
  build and scrubs; no gender question on purpose). Faces sit in a two-column grid on the left
  and the chosen doctor waves on the right. The pick becomes the intern in the office scenes,
  can be changed any time from Settings ("Change your doctor"), and swaps in live.
- **Avatar endpoints.** `GET /api/me/profile` returns `{ avatar }` (null until picked) and
  `PUT /api/me/avatar` with `{ avatar: "doctor_1".."doctor_6" }` saves it on the player (guests
  too; it creates a guest for a brand new visitor). Migration 4 adds `players.avatar`. The app
  also keeps a copy on the device, so a returning player is never asked again while the server
  is slow.

### Changed

- **The intern's sprite sheet is now `doctor_1`.** The office sheets are
  `assets/images/office/characters/doctor_1..6`, with picker faces and previews in
  `assets/images/avatars/`, all packed by `tool/office/characters.py`.
