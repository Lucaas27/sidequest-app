#!/usr/bin/env bash
# Run the native integration tests (integration_test/app_test.dart) on iOS
# Simulators and save screenshots (#116). Boots each simulator, sets its location
# permission and position with simctl, runs the tests, and shuts it down.
#
# Used by the `ios-simulator` CI job (a GitHub macOS runner boots its own
# simulator, so it does not depend on a busy Mac) and by hand on a Mac.
#
# Usage:
#   bash scripts/ios_sim_tests.sh [--out <dir>] [--devices "<name>,<name>,..."]
#
#   --out      screenshot folder, outside the repo (default build/ios_sim_screens)
#   --devices  simulator names. Default: the closest installed to iPhone SE,
#              iPhone 16 and iPhone 16 Pro Max.
set -euo pipefail

die() { echo "ios_sim_tests: $*" >&2; exit 1; }

out="build/ios_sim_screens"
devices=""
while [ $# -gt 0 ]; do
  case "$1" in
    --out) [ $# -ge 2 ] || die "--out needs a folder"; out="$2"; shift 2 ;;
    --devices) [ $# -ge 2 ] || die "--devices needs names"; devices="$2"; shift 2 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

cd "$(dirname "$0")/.."
for tool in flutter xcrun python3; do
  command -v "$tool" >/dev/null 2>&1 || die "$tool is not installed or not on PATH"
done

bundle_id="com.lucaas.sidequest"
mkdir -p "$out"
export SCREENSHOT_DIR="$out"

# Name<TAB>UDID for an installed, available simulator: exact name first, then
# the closest match (same family: SE, "16 Pro Max", "16"), newest runtime first.
resolve() {
  python3 - "$1" <<'PY'
import json, subprocess, sys
want = sys.argv[1]
data = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "devices", "available", "-j"]))
rows = []
for runtime, devs in data["devices"].items():
    if "iOS" not in runtime:
        continue
    for d in devs:
        rows.append((runtime, d["name"], d["udid"]))
rows.sort(reverse=True)
def pick(pred):
    for runtime, name, udid in rows:
        if pred(name):
            return name, udid
exact = pick(lambda n: n == want)
if exact:
    print(f"{exact[0]}\t{exact[1]}"); sys.exit(0)
import re
def num(n):
    m = re.search(r"iPhone (\d+)", n)
    return int(m.group(1)) if m else 0
if "SE" in want:
    kind = lambda n: n.startswith("iPhone SE")
elif "Pro Max" in want:
    kind = lambda n: n.startswith("iPhone") and n.endswith("Pro Max")
else:
    kind = lambda n: re.fullmatch(r"iPhone \d+", n) is not None
cands = sorted({(num(n), n, u) for _, n, u in rows if kind(n)}, reverse=True)
if cands:
    print(f"{cands[0][1]}\t{cands[0][2]}"); sys.exit(0)
# Not installed as a simulator: create one from a device type on the newest
# iOS runtime (CI images ship the runtime but not every device).
types = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "devicetypes", "-j"]))["devicetypes"]
runtimes = [r for r in json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "runtimes", "available", "-j"]))["runtimes"]
    if r["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS")]
tkinds = sorted({(num(t["name"]), t["name"], t["identifier"]) for t in types
                 if kind(t["name"])}, reverse=True)
if tkinds and runtimes:
    runtime = sorted(runtimes, key=lambda r: r["version"])[-1]["identifier"]
    name, ident = tkinds[0][1], tkinds[0][2]
    udid = subprocess.check_output(
        ["xcrun", "simctl", "create", name, ident, runtime]).decode().strip()
    print(f"{name}\t{udid}"); sys.exit(0)
sys.exit(1)
PY
}

booted=""
cleanup() {
  if [ -n "$booted" ]; then
    xcrun simctl shutdown "$booted" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

[ -n "$devices" ] || devices="iPhone SE (3rd generation),iPhone 16,iPhone 16 Pro Max"

flutter pub get >/dev/null

IFS=',' read -r -a names <<<"$devices"
for want in "${names[@]}"; do
  line="$(resolve "$want")" || {
    xcrun simctl list devices available >&2
    xcrun simctl list devicetypes >&2
    die "no simulator close to '$want'"
  }
  name="${line%%$'\t'*}"; udid="${line##*$'\t'}"
  slug="$(printf '%s' "$name" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')"
  echo "== $name ($udid)"

  xcrun simctl boot "$udid" >/dev/null 2>&1 || true
  booted="$udid"
  xcrun simctl bootstatus "$udid" -b >/dev/null

  # Install the app first and set the permission after, so the permission is
  # already decided when the test starts and no system prompt can block it.
  flutter build ios --simulator --debug >/dev/null
  xcrun simctl install "$udid" build/ios/iphonesimulator/Runner.app

  for loc_case in granted denied; do
    echo "-- location: $loc_case"
    if [ "$loc_case" = granted ]; then
      xcrun simctl privacy "$udid" grant location "$bundle_id" || true
      xcrun simctl location "$udid" set 51.5074,-0.1278
    else
      xcrun simctl privacy "$udid" revoke location "$bundle_id" || true
    fi
    flutter drive \
      --driver=test_driver/integration_test.dart \
      --target=integration_test/app_test.dart \
      -d "$udid" \
      --dart-define=LOCATION_CASE="$loc_case" \
      --dart-define=SHOT_PREFIX="$slug"
  done

  xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
  booted=""
done

echo "Screenshots in $out:"
ls "$out"
