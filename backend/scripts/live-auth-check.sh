#!/usr/bin/env bash
# Live account check for a deployed Worker. Prints only HTTP status codes and pass or fail.
#   bash backend/scripts/live-auth-check.sh <worker-base-url> <supabase-project-url>
# Checks: GET /v1/me with no token and with a made-up token both return 401
# (a 503 means the Worker has no Supabase address), and the project's JWKS URL returns 200.
# It sends no real token and prints no token, key, email or user id.
# Straight after a deploy the previous version can still answer for a few seconds, so a
# failing check is tried again for up to a minute (LIVE_CHECK_RETRY_SECONDS) in all.
set -uo pipefail

base="${1:?usage: live-auth-check.sh <worker-base-url> <supabase-url>}"
supa="${2:?usage: live-auth-check.sh <worker-base-url> <supabase-url>}"
me="${base%/}/v1/me"
jwks="${supa%/}/auth/v1/.well-known/jwks.json"
fail=0
deadline=$((SECONDS + ${LIVE_CHECK_RETRY_SECONDS:-60}))

status() { curl -sS -o /dev/null -w '%{http_code}' --max-time 15 "$@" 2>/dev/null || true; }

check() { # name expected curl-arguments...
  local name="$1" expected="$2" got
  shift 2
  got="$(status "$@")"
  while [ "$got" != "$expected" ] && [ "$SECONDS" -lt "$deadline" ]; do
    sleep 5
    got="$(status "$@")"
  done
  if [ "$got" = "$expected" ]; then
    echo "PASS $name: $got"
  else
    echo "FAIL $name: expected $expected, got ${got:-none}"
    fail=1
  fi
}

check "/v1/me without a token" 401 "$me"
check "/v1/me with a made-up token" 401 -H 'Authorization: Bearer not-a-real-token' "$me"
check "Supabase JWKS URL" 200 "$jwks"

if [ "$fail" -eq 0 ]; then echo "Account check passed"; else echo "Account check failed" >&2; fi
exit "$fail"
