### Added

- **Pick-your-own workup (pick mode).** A case can now be played by ordering instead of
  flipping: each card opens its own sheet (History asks questions as a chat, Exam is a tappable
  body map, Labs is an order slip you tick and send, Imaging and Tests are tiles). Every item
  costs minutes from a 60-minute workup clock (40 on Zebra Friday), and the score subtracts one
  point a minute instead of 15 a card. Items come from one fixed catalog for every case and
  player, `shared/workup/catalog.json` (59 items with normal results), and a case writes only
  the results that differ (`workup` in the case JSON). A right call before any of the case's
  deciding items is still a Lucky guess. The debrief adds the minutes used, the differentials
  the workup didn't rule out and the orders the case didn't need; the share grid adds the
  minutes. New endpoint `POST /api/plays/:playId/order` (and the preview's); results are only
  sent once ordered. Five in-review cases are converted (appendicitis, PE, DKA, subarachnoid
  hemorrhage, gallstone pancreatitis) and play in pick mode on the staging preview; every other
  case still plays in flip mode.
