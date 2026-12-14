#!/usr/bin/env bash
# Live account check for a deployed Worker. Prints only HTTP status codes and pass or fail.
#   bash backend/scripts/live-auth-check.sh <worker-base-url> <supabase-project-url>
# Checks: GET /v1/me with no token and with a made-up token both return 401
# (a 503 means the Worker has no Supabase address), and the project's JWKS URL returns 200.
# It sends no real token and prints no token, key, email or user id.
set -uo pipefail

base="${1:?usage: live-auth-check.sh <worker-base-url> <supabase-url>}"
supa="${2:?usage: live-auth-check.sh <worker-base-url> <supabase-url>}"
me="${base%/}/v1/me"
jwks="${supa%/}/auth/v1/.well-known/jwks.json"
fail=0

status() { curl -sS -o /dev/null -w '%{http_code}' --max-time 15 "$@" 2>/dev/null || true; }

check() { # name expected actual
  if [ "$3" = "$2" ]; then
    echo "PASS $1: $3"
  else
    echo "FAIL $1: expected $2, got ${3:-none}"
    fail=1
  fi
}

check "/v1/me without a token" 401 "$(status "$me")"
check "/v1/me with a made-up token" 401 "$(status -H 'Authorization: Bearer not-a-real-token' "$me")"
check "Supabase JWKS URL" 200 "$(status "$jwks")"

if [ "$fail" -eq 0 ]; then echo "Account check passed"; else echo "Account check failed" >&2; fi
exit "$fail"
