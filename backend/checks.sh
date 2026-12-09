#!/usr/bin/env bash
# Backend checks: install, typecheck, lint, and the Worker tests.
# Offline apart from `npm ci`. Makes no changes to tracked files and fails if
# the run leaves git status different from how it found it.
set -euo pipefail

cd "$(dirname "$0")"

export WRANGLER_SEND_METRICS=false
export DO_NOT_TRACK=1
export CI=1

status_before="$(git -C .. status --porcelain --untracked-files=all)"

npm ci --no-audit --no-fund
npm run typecheck
npm run lint
npm test
bash scripts/test-deploy-config.sh

status_after="$(git -C .. status --porcelain --untracked-files=all)"
if [ "$status_before" != "$status_after" ]; then
  echo "backend/checks.sh changed git status. Tracked files must not change during checks:" >&2
  diff <(printf '%s\n' "$status_before") <(printf '%s\n' "$status_after") >&2 || true
  exit 1
fi

echo "backend checks passed"
