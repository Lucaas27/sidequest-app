# Sidequest API (backend)

A Cloudflare Worker named `sidequest-api`. It serves the v1 contract in
[`openapi.yaml`](openapi.yaml) (design and provider mapping: issue #68). It implements
app configuration, activity search and detail, health, and reverse place lookup; it
answers `501` for planned v1 routes until their jobs land. The Geoapify adapter (places search and reverse
geocoding) is in `src/providers/geoapify.ts`; the Viator and Ticketmaster adapters come
in #86 and #87.

## Requirements

- Node 24 (CI uses 24). Wrangler 4 and vitest run on it.
- An account is only needed to deploy. Local development needs none.

## Run locally

```bash
cd backend
npm ci
npm run dev          # wrangler dev, serves on http://localhost:8787
curl http://localhost:8787/v1/health
```

Local bindings (KV `CACHE`, D1 `DB`) are simulated by Wrangler and are empty.

## Local secrets

`wrangler dev` reads `backend/.dev.vars` (or `.dev.vars.<env>`). Both names are
gitignored at the repo root. Put one `NAME=value` per line:

```
# backend/.dev.vars: local only, never committed
VIATOR_API_KEY=<your key>
GEOAPIFY_API_KEY=<your key>
```

`GEOAPIFY_API_KEY` is needed for `GET /v1/places/reverse` locally. Without it the route
answers `500` with an error body. In deployed environments set it with
`wrangler secret put GEOAPIFY_API_KEY` (per environment, with `--env staging` or
`--env production`). Real values come from the owner's accounts. Tests
never read this file and never need a key. Do not paste a key into code, tests,
fixtures, logs or docs. See `docs/SECRETS.md` for where each secret lives and how
to rotate it.

## Configuration

`wrangler.toml` declares the bindings by name only:

- `GEOAPIFY_API_KEY`: Worker secret for the places provider (never in `wrangler.toml`)
- `CACHE`: KV namespace (search cache, #89)
- `DB`: D1 database (saved spots, preferences, devices)
- `API_VERSION`: returned by `/v1/health`
- `MIN_BUILD` and `LATEST_BUILD`: supported app build thresholds (plain worker variables)
- `UPDATE_MESSAGE`: optional copy shown in update prompts
- `STORE_URL`: TestFlight or app store destination shown by the update button
- `[env.staging]` and `[env.production]`: deploy targets. Resource IDs are
  created in the owner's Cloudflare account and are not committed.

## Deploy

`.github/workflows/deploy-backend.yml` deploys the Worker.

- **Staging:** every push to `main` that touches `backend/`. The run executes
  `backend/checks.sh`, then `wrangler deploy --env staging`.
- **Production:** a manual run. In the Actions tab choose *Deploy backend*, then
  *Run workflow*, and keep `environment` set to `production`. The run fails unless
  it is started from `main`.
- **Smoke test:** after each deploy, `backend/scripts/smoke-health.sh` calls
  `GET /v1/health` on the workers.dev URL that wrangler prints. Any answer other than
  `200` fails the run. The check retries for about 25 seconds while the version
  propagates.
- **Secrets:** the workflow needs the repository secrets `CLOUDFLARE_API_TOKEN` and
  `CLOUDFLARE_ACCOUNT_ID`. Without them the deploy job is skipped, so the run stays
  green. Pull requests and forks never reach the secrets. The workflow has no
  `pull_request` trigger.
- **Worker secrets are not deployed by the workflow.** Set `GEOAPIFY_API_KEY` once
  per environment with `npx wrangler secret put GEOAPIFY_API_KEY --env staging` (or
  `--env production`). A deploy keeps the secrets already set.

Deploy by hand from a clean `main` checkout only when the workflow is unavailable:
`cd backend && npx wrangler deploy --env staging`.

## Rollback

Each deploy creates a new Worker version. Roll back to a previous one with
`wrangler rollback`. It changes only the code and config of the Worker, not its data.

```bash
cd backend
npx wrangler deployments list --env production   # the current deployment and the ones before it
npx wrangler versions list --env production      # version IDs, newest first
npx wrangler rollback <version-id> --env production -m "rollback: <reason>" -y
npx wrangler deployments list --env production   # confirm the rolled-back version is live
bash scripts/smoke-health.sh https://sidequest-api.<subdomain>.workers.dev
```

Use `--env staging` for staging. Rolling back the code does not undo D1 or KV
changes. A schema change needs its own fix-forward migration.

Because the workflow always deploys the current `main`, a rollback is temporary. Fix
the cause on `main` and deploy again, or revert the commit on `main` so the next
staging deploy does not put the bad version back.

## Checks

```bash
bash backend/checks.sh
```

It runs `npm ci`, `tsc` (typecheck), a strict-flags `tsc` pass (lint, see below)
and `vitest` inside the Workers runtime. It makes no network calls beyond
`npm ci`, and it fails if the run changes `git status`.

Lint is `tsc` with `--noUnusedLocals`, `--noUnusedParameters` and the other
strict flags. ESLint is not approved for this repo (see #83). Ask before adding it.

## Tests

- `test/health.test.ts` calls `/v1/health` through the Worker and checks the body
  against the `Health` schema.
- `test/support/contract.ts` is a small JSON Schema checker for the keywords
  `openapi.yaml` uses. It reads the contract file directly, so the contract is the
  single source. `openapi.yaml` is JSON-syntax YAML for that reason.
- `test/fixtures/` holds hand-written fixtures. No provider is called.

## Layout

```
src/index.ts              Worker entry: routes, error bodies
src/types.ts              Types that mirror openapi.yaml
src/providers/adapter.ts  ActivityProvider interface (search, detail)
src/providers/fake.ts     FakeProvider for tests
test/                     Vitest suites (Workers pool)
worker-configuration.d.ts Generated by `npx wrangler types` (rerun after editing wrangler.toml)
```
