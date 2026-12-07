#!/usr/bin/env bash
# Regenerates the Sidequest app icons, the iOS launch mark and the web icons
# from the Loop mark. Writes files under ios/ and web/; review the diff.
#
# Usage: bash scripts/render_brand_icons.sh   (from anywhere in the repo)
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test scripts/render_brand_icons_test.dart
