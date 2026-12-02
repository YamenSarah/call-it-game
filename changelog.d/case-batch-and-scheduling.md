### Added

- **First 16 cases, waiting for physician review.** DKA, PE, appendicitis, ruptured ectopic,
  pneumococcal pneumonia, gallstone pancreatitis, meningococcal meningitis, type A dissection,
  SAH, spontaneous pneumothorax, GCA, adrenal crisis, pheochromocytoma, TTP, Guillain-Barré and
  acute intermittent porphyria (11 common, 5 rare). All `in_review`, so none is served yet
  (PR #5).
- **Cases scheduled by date.** Optional `scheduledFor` pins a case to a day; unpinned served cases
  rotate. `npm run cases:schedule -- <from> [--write]` gives approved cases the next free days.
  Every case file is now validated, and file names must match case ids (PR #5).
