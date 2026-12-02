### Added

- **Feedback on near-miss and wrong calls.** A near miss says the answer is close and asks for
  more specificity, with no heart lost. A wrong call says a heart was lost and how many are left.
  The bloc now records every call (`CaseState.calls`) with its verdict.
- **Result label and hearts lost on the debrief.** The debrief opens with the server's label
  (Sharp call, Solid workup, Got there, Transferred), then the diagnosis, score, hearts lost and
  near misses. `Debrief` parses the `label` the server already sent.
- **Share grid on the debrief.** A Wordle-style text grid (🟧 flipped, ⬛ skipped, in the fixed
  card order, then hearts left, score and label) with a Share button that copies it to the
  clipboard. Never names the diagnosis.

### Changed

- **Goldens render real fonts.** `app/test/flutter_test_config.dart` loads Roboto and Material
  Icons from the Flutter SDK and an 8 KB Noto Color Emoji subset (`app/test/fonts/`), so golden
  diffs show readable text and emoji instead of test-font blocks. All goldens were regenerated.
