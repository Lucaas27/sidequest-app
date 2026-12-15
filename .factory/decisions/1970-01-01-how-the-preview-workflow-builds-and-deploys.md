# How the preview workflow builds and deploys

Recorded 1970-01-01 by the software factory, job `cb6bc51a-3203-4836-887e-ac5ee860b639`.

## Context

web-preview.yml runs on every push to main and by hand, with concurrency group web-preview (cancel-in-progress).

## Decision

A secrets job (same as deploy-backend.yml) skips the preview job with a warning and a summary line when CLOUDFLARE_API_TOKEN or CLOUDFLARE_ACCOUNT_ID is missing. The address is vars.PREVIEW_URL, else https://sidequest-preview.<subdomain>.workers.dev from GET /accounts/{id}/workers/subdomain. It must be https://<host> with no path. Only the address step and the wrangler deploy step see the secrets. The build is flutter build web --release with ACTIVITY_SOURCE=api and API_BASE_URL=<address> only, no Supabase config. The artifact web-preview (3 days) is still uploaded for scripts/preview/.

## Consequences

No new secrets are needed. Preview files are excluded from the deploy-backend push paths. Never print the token, the account id or the raw API response.
