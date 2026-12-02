# Changelog

Every release of Call It, for the people who work on it. Releases follow
[semantic versioning](https://semver.org/) (the version is `version` in `server/package.json` and
`app/pubspec.yaml`, kept equal) and the format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

A release is the pull request that promotes `staging` to `main`. Until then, each pull request's
notes wait in their own file in `changelog.d/`, and the release gathers them here. The `release`
skill (`.claude/skills/release/SKILL.md`) has the steps.

What is live and what is only on staging, feature by feature, is in the features catalog:
https://claude.ai/artifact/QqYrP2vXjTDMxotEvoLb51

## [Unreleased]

<!-- Don't write entries here. Every PR editing this one spot is what causes changelog merge conflicts. Add your own file in changelog.d/ instead (see changelog.d/README.md); the release moves them here with `node scripts/changelog.mjs <version>`. scripts/check.sh and CI fail if entries appear under this heading. -->
