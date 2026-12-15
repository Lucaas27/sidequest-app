# Web preview is a Cloudflare Worker behind Access

Recorded 1970-01-01 by the software factory, job `cb6bc51a-3203-4836-887e-ac5ee860b639`.

## Context

The owner chose option C on 2026-12-14 and on 2026-12-15 asked for a dedicated Access-protected hostname with no public address.

## Decision

The Worker sidequest-preview (backend/wrangler.preview.toml, backend/src/preview.ts) has workers_dev = false, preview_urls = false and a single string route "PREVIEW_HOSTNAME/*" that is filled in at deploy time. It serves build/web and forwards /v1/* only to sidequest-api-staging through a service binding and makes no other requests.

## Consequences

The tracked toml cannot be deployed as it is. Use a plain string route so wrangler finds the zone itself; an object route without zone_name is rejected by wrangler. Tests check the staging-only binding and that preview.ts calls only its bindings.
