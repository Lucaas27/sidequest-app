#!/usr/bin/env bash
# Serve the downloaded web preview on the Tailscale address only.
# Runs in the foreground (Paseo supervises it). Stop with stop.sh.
#
# Configuration (environment, or untracked file .preview/preview.env):
#   PREVIEW_BIND_ADDR  required. Tailscale IPv4 (100.64.0.0/10), e.g. 100.x.y.z
#   PREVIEW_PORT       optional. Default 8080.
#   PREVIEW_SITE_DIR   optional. Default .preview/site (contents of the artifact).
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
preview_dir="$repo_root/.preview"
env_file="$preview_dir/preview.env"

if [[ -f "$env_file" ]]; then
  # shellcheck source=/dev/null
  source "$env_file"
fi

bind_addr="${PREVIEW_BIND_ADDR:-}"
port="${PREVIEW_PORT:-8080}"
site_dir="${PREVIEW_SITE_DIR:-$preview_dir/site}"

if [[ -z "$bind_addr" ]]; then
  echo "PREVIEW_BIND_ADDR is not set. Set it to this host's Tailscale IPv4 address." >&2
  exit 1
fi

# Accept only Tailscale's CGNAT range 100.64.0.0/10 (100.64.x.x to 100.127.x.x).
# This rejects 0.0.0.0, 127.0.0.1 and any public address.
if ! [[ "$bind_addr" =~ ^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
  echo "PREVIEW_BIND_ADDR must be a Tailscale address in 100.64.0.0/10." >&2
  exit 1
fi

if ! [[ "$port" =~ ^[0-9]{2,5}$ ]] || (( port < 1024 || port > 65535 )); then
  echo "PREVIEW_PORT must be a port number between 1024 and 65535." >&2
  exit 1
fi

if [[ ! -f "$site_dir/index.html" ]]; then
  echo "No preview found at $site_dir. Run fetch_latest.sh first." >&2
  exit 1
fi

mkdir -p "$preview_dir"
# exec keeps this PID, so the PID file points at the server process itself.
echo "$$" > "$preview_dir/serve.pid"
echo "Serving $site_dir on http://$bind_addr:$port/"
exec python3 -m http.server "$port" --bind "$bind_addr" --directory "$site_dir"
