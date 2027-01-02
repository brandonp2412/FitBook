#!/usr/bin/env bash
# The single source of truth for "is this app OK": verifies dependencies,
# regenerates code, then fails on unformatted code, stale generated files,
# analyzer issues or test failures. Used by
# both .githooks/pre-push and the release workflow, so there's exactly one place
# that defines what passing means.
set -euo pipefail

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"

# F-Droid builds with --enforce-lockfile. Do the same here so an SDK/submodule
# change cannot silently rewrite pubspec.lock in CI and fail only downstream.
flutter/bin/flutter pub get --enforce-lockfile
flutter/bin/dart run build_runner build

echo "== formatting =="
flutter/bin/dart format --output=none --set-exit-if-changed lib test

# Generated code and the lockfile must already be committed.
git diff --exit-code -- lib test pubspec.lock

echo "== analyzing =="
flutter/bin/flutter analyze lib test
flutter/bin/dart run dart_code_linter:metrics analyze --fatal-style lib test integration_test tool

echo "== testing =="
flutter/bin/flutter test

echo "== Android release verification tests =="
python3 scripts/test-verify-android-release.py
