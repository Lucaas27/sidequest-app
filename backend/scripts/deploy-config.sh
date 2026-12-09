#!/usr/bin/env bash
# Build a temporary Wrangler config from separate non-secret environment IDs.
set -euo pipefail

staging_id="${CACHE_KV_ID_STAGING:-}"
production_id="${CACHE_KV_ID_PRODUCTION:-}"
if [[ -z "$staging_id" || -z "$production_id" ]]; then
  echo "Deploy skipped: set both CACHE_KV_ID_STAGING and CACHE_KV_ID_PRODUCTION." >&2
  exit 2
fi
uuid='^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$'
if [[ ! "$staging_id" =~ $uuid || ! "$production_id" =~ $uuid ]]; then
  echo "Deploy skipped: KV namespace IDs must be Cloudflare UUIDs." >&2
  exit 2
fi
if [[ "${staging_id,,}" == "${production_id,,}" ]]; then
  echo "Deploy skipped: staging and production KV namespace IDs must differ." >&2
  exit 2
fi

config="$(dirname "$0")/../wrangler.deploy.toml"
python3 - "$staging_id" "$production_id" "$(dirname "$0")/../wrangler.toml" "$config" <<'PY'
import pathlib
import sys

staging_id, production_id, source, destination = sys.argv[1:]
text = pathlib.Path(source).read_text()
text = text.replace('id = "replace-with-staging-kv-id"', f'id = "{staging_id}"')
text = text.replace('id = "replace-with-production-kv-id"', f'id = "{production_id}"')
pathlib.Path(destination).write_text(text)
PY
echo "$config"
