#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

staging_id=11111111-1111-4111-8111-111111111111
production_id=22222222-2222-4222-8222-222222222222
config=wrangler.deploy.toml
cleanup() { rm -f "$config"; }
trap cleanup EXIT

if CACHE_KV_ID_STAGING= CACHE_KV_ID_PRODUCTION= bash scripts/deploy-config.sh 2>error.txt; then
  echo 'Expected missing IDs to fail.' >&2
  exit 1
fi
grep -q 'set both CACHE_KV_ID_STAGING and CACHE_KV_ID_PRODUCTION' error.txt
rm error.txt

if CACHE_KV_ID_STAGING="$staging_id" CACHE_KV_ID_PRODUCTION="$staging_id" bash scripts/deploy-config.sh 2>error.txt; then
  echo 'Expected shared IDs to fail.' >&2
  exit 1
fi
grep -q 'must differ' error.txt
rm error.txt

if CACHE_KV_ID_STAGING=not-a-uuid CACHE_KV_ID_PRODUCTION="$production_id" bash scripts/deploy-config.sh 2>error.txt; then
  echo 'Expected malformed IDs to fail.' >&2
  exit 1
fi
grep -q 'must be Cloudflare UUIDs' error.txt
rm error.txt

CACHE_KV_ID_STAGING="$staging_id" CACHE_KV_ID_PRODUCTION="$production_id" bash scripts/deploy-config.sh >/dev/null
grep -A4 '^\[env.staging\]' "$config" | grep -q "id = \"$staging_id\""
grep -A4 '^\[env.production\]' "$config" | grep -q "id = \"$production_id\""
if grep -q 'replace-with-' "$config"; then
  echo 'Unresolved KV ID placeholder in generated config.' >&2
  exit 1
fi
echo 'deploy configuration checks passed'
