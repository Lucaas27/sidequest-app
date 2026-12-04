#!/usr/bin/env bash
# The repo's checks. Exit 0 only when the branch is fit to review.
#
# The gate runs this script from the main checkout with the job's worktree as
# the working directory. Keep it fast, deterministic and non-interactive: no
# watch modes, no prompts, nothing that rewrites files.
#
# Mirrors .github/workflows/ci.yml (Flutter 3.50.1, stable channel):
#   flutter pub get
#   dart format --set-exit-if-changed .
#   flutter analyze
#   flutter test
set -euo pipefail

flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
# Factory runtime policy and PR adoption (factory/bin/job). Prefers Python 3.13
# (verified here; the system python3 on this Mac is 3.9). CI sets up 3.13 as python3.
PYTHON="${FACTORY_PYTHON:-$(command -v python3.13 || command -v python3)}"
"$PYTHON" factory/tests/test_job.py
