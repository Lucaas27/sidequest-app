#!/usr/bin/env bash
# Adds the Google Maps JavaScript loader to a built web app, from the
# MAPS_API_KEY environment variable. It edits build/web/index.html only
# (untracked build output); web/index.html stays free of any key.
#
#   MAPS_API_KEY=<your-key> tool/add_maps_key_to_web_build.sh
#
# Build first with: flutter build web --dart-define=MAPS_API_KEY=<your-key>
set -euo pipefail

index="build/web/index.html"
if [ -z "${MAPS_API_KEY:-}" ]; then
  echo "Set MAPS_API_KEY in the environment." >&2
  exit 1
fi
if [ ! -f "$index" ]; then
  echo "$index not found. Run flutter build web first." >&2
  exit 1
fi
loader="<script src=\"https://maps.googleapis.com/maps/api/js?key=${MAPS_API_KEY}\"></script>"
tmp="$(mktemp)"
awk -v loader="$loader" '/<\/head>/ { print loader } { print }' "$index" > "$tmp"
mv "$tmp" "$index"
echo "Added the Maps loader to $index"
