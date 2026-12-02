### Added

- **Changelog without merge conflicts.** Each PR adds its own file in `changelog.d/`; the release
  gathers them into `CHANGELOG.md` with `node scripts/changelog.mjs <version>`, and
  `scripts/check.sh` and CI reject entries written straight into `CHANGELOG.md`. New `release`
  skill for promoting `staging` to `main`.
- **Features catalog.** A living page of every feature and whether it is live, on staging or in
  review, for marketing and SEO work: https://claude.ai/artifact/QqYrP2vXjTDMxotEvoLb51. Updated with each merge and release.
