#!/usr/bin/env bash
# Runs every local check CI runs: Flutter analyze, format, tests (unit, widget,
# Flame, golden) and the server's lint, typecheck, tests and build.
# Also checks the changelog entry files (changelog.d/) and the changelog script's tests.
# Usage: scripts/check.sh [app|server]   (default: both)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:-all}"

echo "== changelog: entry files and script tests"
cd "$root"
node scripts/changelog.mjs --check
node --test --test-reporter=dot scripts/*.test.mjs

if [[ "$target" == all || "$target" == app ]]; then
  echo "== app: analyze, format, test"
  cd "$root/app"
  flutter pub get >/dev/null
  flutter analyze --fatal-infos
  dart format --output=none --set-exit-if-changed lib test
  flutter test
fi

if [[ "$target" == all || "$target" == server ]]; then
  echo "== server: lint, typecheck, test, build"
  cd "$root/server"
  npm ci --silent
  npm run lint
  npm run typecheck
  npm test
  npm run build
fi
echo "All checks passed."
