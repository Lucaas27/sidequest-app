#!/usr/bin/env bash
# Build a signed release of Sidequest with the personal team and install it on an
# iPhone (#109). Run by hand on this Mac. Nothing calls this script: no hook, no
# CI job, no schedule. See docs/RELEASE.md.
#
# Usage:
#   bash scripts/install_ios.sh [--config config/dev.json] [--device <udid|name>]
#   bash scripts/install_ios.sh --no-codesign [--config config/dev.json]
#
#   --config        dart-define file (default config/dev.json)
#   --device        iPhone to install on (UDID or name). Without it, the paired
#                   iPhones are listed and you choose one.
#   --no-codesign   build without signing and stop. Nothing is installed, and
#                   no signing material is needed.
set -euo pipefail

usage() { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "install_ios: $*" >&2; exit 1; }

config="config/dev.json"
device=""
codesign=1

while [ $# -gt 0 ]; do
  case "$1" in
    --config) [ $# -ge 2 ] || die "--config needs a file"; config="$2"; shift 2 ;;
    --device) [ $# -ge 2 ] || die "--device needs a UDID or name"; device="$2"; shift 2 ;;
    --no-codesign) codesign=0; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown argument: $1" ;;
  esac
done

cd "$(dirname "$0")/.."

for tool in flutter git xcrun; do
  command -v "$tool" >/dev/null 2>&1 || die "$tool is not installed or not on PATH"
done

[ -f "$config" ] || die "config file not found: $config (copy the .example file, see docs/RELEASE.md)"

# The build must match a commit. A dirty worktree could ship code nobody reviewed.
if [ -n "$(git status --porcelain --untracked-files=all)" ]; then
  git status --short >&2
  die "the worktree has changes. Commit or discard them, then run again."
fi

# Marketing version from pubspec.yaml (the part before '+').
version_line="$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | head -n 1)"
[ -n "$version_line" ] || die "no version: line in pubspec.yaml"
version="${version_line%%+*}"

# Persist the last number outside the worktree so even two invocations in the
# same second (or a clock adjustment) cannot reuse a number.
state_dir="$HOME/.sidequest"
mkdir -p "$state_dir"
lock="$state_dir/ios-build-number.lock"
mkdir "$lock" 2>/dev/null || die "another build is choosing a build number; try again"
trap 'rm -f "$lock/number"; rmdir "$lock" 2>/dev/null || true' EXIT
build="$(date -u +%Y%m%d%H%M%S)"
if [ -f "$state_dir/ios-build-number" ]; then
  previous="$(cat "$state_dir/ios-build-number")"
  case "$previous" in ''|*[!0-9]*) die "invalid saved build number in $state_dir/ios-build-number" ;; esac
  if [ "$build" -le "$previous" ]; then build=$((previous + 1)); fi
fi
printf '%s\n' "$build" > "$lock/number"
mv "$lock/number" "$state_dir/ios-build-number"
rmdir "$lock"
trap - EXIT

echo "Sidequest iOS release"
echo "  version:      $version"
echo "  build number: $build"
echo "  config:       $config"
if [ "$codesign" -eq 1 ]; then
  echo "  signing:      personal team (ios/Flutter/Signing.xcconfig)"
else
  echo "  signing:      none (--no-codesign, dry run)"
fi

if [ "$codesign" -eq 1 ]; then
  signing="ios/Flutter/Signing.xcconfig"
  [ -f "$signing" ] || die "$signing is missing. Copy ios/Flutter/Signing.xcconfig.example and set DEVELOPMENT_TEAM (docs/RELEASE.md)."
  team="$(sed -n 's/^DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*//p' "$signing" | tr -d '[:space:]')"
  case "$team" in
    XXXXXXXXXX) die "set DEVELOPMENT_TEAM in $signing to your personal team ID" ;;
    [A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]) ;;
    *) die "DEVELOPMENT_TEAM in $signing is not a ten-character team ID (still XXXXXXXXXX?)" ;;
  esac
fi

# Symbols stay outside the repo: they turn an obfuscated crash trace back into names.
symbols="$HOME/sidequest-symbols/$version-$build"
mkdir -p "$symbols"

build_flags=(
  --release
  --obfuscate
  "--split-debug-info=$symbols"
  "--dart-define-from-file=$config"
  "--build-name=$version"
  "--build-number=$build"
  "--dart-define=FLUTTER_BUILD_NUMBER=$build"
)
if [ "$codesign" -eq 0 ]; then
  build_flags+=(--no-codesign)
fi

echo "Building (flutter build ios)..."
flutter build ios "${build_flags[@]}"

app="build/ios/iphoneos/Runner.app"
[ -d "$app" ] || die "build finished but $app is missing"

if [ "$codesign" -eq 0 ]; then
  echo "Dry run done: built without signing. Nothing was installed."
  echo "Symbols: $symbols"
  exit 0
fi

# Lists the paired iPhones as: UDID<TAB>name<TAB>state. Simulators are skipped.
list_iphones() {
  local json
  json="$(mktemp "${TMPDIR:-/tmp}/sidequest-devices.XXXXXX")"
  xcrun devicectl list devices --json-output "$json" >/dev/null
  /usr/bin/python3 -I - "$json" <<'PY'
import json, sys

with open(sys.argv[1]) as f:
    data = json.load(f)
for d in data.get("result", {}).get("devices", []):
    properties = d.get("properties", {})
    hw = d.get("hardwareProperties") or properties.get("hardware", {})
    conn = d.get("connectionProperties") or properties.get("connection", {})
    if hw.get("deviceType") != "iPhone" or hw.get("reality") == "simulated":
        continue
    if conn.get("pairingState") != "paired":
        continue
    name = d.get("deviceProperties", {}).get("name") or properties.get("name") or hw.get("marketingName") or "iPhone"
    identifier = hw.get("udid") or d.get("identifier")
    if identifier:
        print("\t".join([identifier, name, conn.get("tunnelState") or conn.get("state", "unknown")]))
PY
  rm -f "$json"
}

iphones="$(list_iphones)"
count="$(printf '%s' "$iphones" | grep -c . || true)"

if [ "$count" -eq 0 ]; then
  die "no paired iPhone found. Unlock the phone, connect it by cable (or pair it over Wi-Fi in Xcode > Window > Devices and Simulators), and trust this Mac."
fi

# Installing is always started by a person at a terminal.
[ -t 0 ] || die "installing needs an interactive terminal. Run the script yourself."

if [ -z "$device" ]; then
  if [ "$count" -eq 1 ]; then
    device="$(printf '%s' "$iphones" | cut -f1)"
    echo "Found one iPhone: $(printf '%s' "$iphones" | cut -f2)"
  else
    echo "Paired iPhones:"
    i=0
    while IFS=$'\t' read -r udid name state; do
      i=$((i + 1))
      echo "  $i) $name ($state) $udid"
    done <<< "$iphones"
    printf 'Install on which one? [1-%s] ' "$count"
    read -r choice
    case "$choice" in
      ''|*[!0-9]*) die "not a number: $choice" ;;
    esac
    [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ] || die "choice out of range: $choice"
    device="$(printf '%s\n' "$iphones" | sed -n "${choice}p" | cut -f1)"
  fi
fi

echo "Installing $version ($build) on $device..."
xcrun devicectl device install app --device "$device" "$app"

echo "Installed $version ($build). If iOS says the developer is not trusted, see docs/RELEASE.md (VPN & Device Management)."
