#!/usr/bin/env bash
# Smoke test for a deployed Worker: GET <base-url>/v1/health must return 200.
# Retries while a new version propagates. Exits non-zero if it never returns 200.
#   bash backend/scripts/smoke-health.sh https://sidequest-api-staging.<subdomain>.workers.dev
set -euo pipefail

base="${1:?usage: smoke-health.sh <base-url>}"
attempts="${SMOKE_ATTEMPTS:-6}"
delay="${SMOKE_DELAY:-5}"
url="${base%/}/v1/health"

for ((i = 1; i <= attempts; i++)); do
  code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 15 "$url" || true)"
  if [ "$code" = "200" ]; then
    echo "health ok: 200 from $url"
    exit 0
  fi
  echo "attempt $i/$attempts: HTTP ${code:-none} from $url"
  if [ "$i" -lt "$attempts" ]; then
    sleep "$delay"
  fi
done

echo "health check failed: $url did not return 200" >&2
exit 1
