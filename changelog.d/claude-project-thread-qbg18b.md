### Added

- **Welcome dialog for new players.** The first Start shift opens a short sheet saying what Call It
  is (a daily clinical case, a fun way to keep clinical reasoning sharp, ranks and leagues) before
  the doctor picker. It has its own `welcome_seen` setting.

### Changed

- **First-shift tour comes before the opening scene.** A new player now reads the tour first and
  the office scene plays after it closes. Players arriving from a league invite still get the
  invite first and the tour on a later visit.
- **How to play and the tour describe the time budget.** Tokens and flipping cards are gone from
  both: ordering the workup against a 60-minute clock, a point per minute, hearts, the deciding
  check and lucky guess, and Zebra Friday's 40 minutes. The Clean call achievement now says
  "ordering only the check that settles it".
- **The demo STEMI case uses pick-your-own workup and a newer patient.** It was the only served
  case, so every new player got flip cards, tokens and an older patient sprite. Its results,
  helpful items, deciding check (ECG) and differentials need physician review before release.
  The API tests keep a frozen flip-mode copy in `server/src/http/testCases/`.
- **Every case uses pick-your-own workup.** The 27 cases that still flipped cards now have order
  results, helpful orders, item-level deciding checks and differentials, all for physician review
  (none is served yet). Flip mode still works in the server for old plays.
- **Ten general items on the order menu.** Uric acid, cortisol and metanephrines, vitamins and
  iron, infection serology, urine lab tests, ultrasound of a lump, head artery ultrasound, CT neck,
  CT aortogram and swab PCR (catalog version 2). The menu is still the same for every case; their
  normal values need physician review.
