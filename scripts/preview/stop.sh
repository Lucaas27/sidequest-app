#!/usr/bin/env bash
# Stop the preview server started by serve.sh. Safe to run when nothing is running.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
pid_file="$repo_root/.preview/serve.pid"

if [[ ! -f "$pid_file" ]]; then
  echo "No preview server is recorded as running."
  exit 0
fi

pid="$(cat "$pid_file")"
rm -f "$pid_file"

# Only signal the PID if it is still our http.server, in case the PID was reused.
if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null \
  && tr '\0' ' ' < "/proc/$pid/cmdline" | grep -q "http.server"; then
  kill "$pid"
  echo "Stopped preview server (pid $pid)."
else
  echo "Preview server was not running."
fi
