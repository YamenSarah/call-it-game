### Added

- **Diagnosis suggestions in the call box.** Typing two or more letters shows up to six
  diagnoses from a fixed list of about 540 (`shared/diagnoses/diagnoses.json`), matched on the
  name or an alias ("DKA" finds Diabetic ketoacidosis and says so), with accents and British
  spellings folded. Picking one only fills the field: the player still presses Call it, and
  Enter calls exactly what was typed, so a suggestion never costs a heart. If the list fails to
  load the box works as plain text.
- **`GET /api/diagnoses`.** Returns the whole list, the same for every player and day, cached for
  an hour. It takes no case, play or date, so it cannot hint at the day's answer; suggestions are
  ranked on the device from the typed text only.

### Changed

- **Synonyms count when judging a call.** An answer the case doesn't list is looked up in the
  diagnosis list, and the entry's other names are tried against the case's accepted answers and
  near misses ("Wegener's granulomatosis" now counts for granulomatosis with polyangiitis). The
  case's own lists always decide first, and tests check that no listed near miss becomes correct.
  Every verdict the list adds is pinned in
  `server/src/diagnoses/__snapshots__/synonymVerdicts.json`, so a list edit that changes scoring
  shows up in review (today: 7 extra answers across 5 cases, 1 correct and 6 near misses).
- **Answer matching ignores accents and British "ae"/"oe".** "Sjögren", "haemorrhage" and
  "oesophageal" match "Sjogren", "hemorrhage" and "esophageal".
