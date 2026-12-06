#!/usr/bin/env bash
# The repo's checks. Exit 0 only when the branch is fit to review.
#
# The gate runs this script from the main checkout with the job's worktree as
# the working directory. Keep it fast, deterministic and non-interactive: no
# watch modes and no prompts.
#
# The checks are read-only. They may build and cache outside tracked files, but
# they must leave `git status` exactly as they found it. A tool that rewrites a
# tracked file (Flutter does this when analysis_options.yaml lacks the build and
# platform excludes) or writes new files (Python bytecode) fails the run here,
# so a dirty worktree never reaches review.
#
# Mirrors .github/workflows/ci.yml (Flutter 3.50.1, stable channel):
#   flutter pub get
#   dart format --set-exit-if-changed .
#   flutter analyze
#   flutter test
set -euo pipefail

snapshot() { git status --porcelain --untracked-files=all; }
before="$(snapshot)"

flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test

# Backend checks (#83). The Cloudflare Worker in backend/ brings its own script;
# until that folder exists this is skipped.
if [ -f backend/checks.sh ]; then
  bash backend/checks.sh
fi

# Factory runtime policy and PR adoption (factory/bin/job). Prefers Python 3.13
# (verified here; the system python3 on this Mac is 3.9). CI sets up 3.13 as python3.
# PYTHONDONTWRITEBYTECODE keeps __pycache__ out of the worktree.
PYTHON="${FACTORY_PYTHON:-$(command -v python3.13 || command -v python3)}"
export PYTHONDONTWRITEBYTECODE=1
"$PYTHON" factory/tests/test_job.py
"$PYTHON" factory/tests/test_checks_guard.py
"$PYTHON" factory/tests/test_codex_context.py

after="$(snapshot)"
if [ "$before" != "$after" ]; then
  echo "checks.sh changed the worktree. The checks must not write tracked or new files:" >&2
  diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") >&2 || true
  exit 1
fi
