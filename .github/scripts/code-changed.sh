#!/usr/bin/env bash
# Writes code=false when a pull request changes only documents, so the Flutter steps can be skipped.
# Anything else, and every push to main, is code=true. DESIGN.md counts as code: the theme tests read it.
set -euo pipefail

code=true
if [ -n "${BASE:-}" ]; then
  files="$(git diff --name-only --no-renames "$BASE...HEAD")"
  if [ -n "$files" ] && ! grep -qvE '^docs/|\.md$' <<<"$files" && ! grep -qx 'DESIGN\.md' <<<"$files"; then
    code=false
  fi
fi
echo "code=$code" >>"${GITHUB_OUTPUT:-/dev/stdout}"
