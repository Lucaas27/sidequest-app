#!/usr/bin/env bash
# Download the newest successful web-preview artifact into an empty directory.
# Usage: fetch_latest.sh <empty-destination-dir>
# Requires: gh (authenticated). Does not install or run the Flutter SDK.
set -euo pipefail

readonly WORKFLOW="web-preview.yml"
readonly ARTIFACT="web-preview"

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <empty-destination-dir>" >&2
  exit 2
fi

dest="$1"
mkdir -p "$dest"
if [[ -n "$(ls -A "$dest")" ]]; then
  echo "Destination must be empty: $dest" >&2
  exit 1
fi

run_id="$(gh run list --workflow "$WORKFLOW" --status success --limit 1 \
  --json databaseId --jq '.[0].databaseId')"

if [[ -z "$run_id" || "$run_id" == "null" ]]; then
  echo "No successful $WORKFLOW run found." >&2
  exit 1
fi

gh run download "$run_id" --name "$ARTIFACT" --dir "$dest"
echo "Downloaded $ARTIFACT from run $run_id into $dest"
