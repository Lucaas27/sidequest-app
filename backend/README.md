# Sidequest API (backend)

A Cloudflare Worker named `sidequest-api`. It serves the v1 contract in
[`openapi.yaml`](openapi.yaml) (design and provider mapping: issue #68). Activity
search and details, reverse geocoding, health, app config and the sign-in check on
`/v1/me`, saved spots and preferences are built. The device route
answers `501`. The adapters for Geoapify, Viator, Ticketmaster and Skiddle are in
`src/providers/`.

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

Local bindings (KV `CACHE`) are simulated by Wrangler and are empty.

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

- `CACHE`: KV namespace (search cache, #89). The staging and production ids are
  placeholders in the file. They are filled in at deploy time from the variables
  `KV_NAMESPACE_ID_STAGING` and `KV_NAMESPACE_ID_PRODUCTION` and written to
  `wrangler.generated.toml`, which is git-ignored. Staging and production use
  different namespaces.
- `API_VERSION`: returned by `/v1/health`
- Worker secrets, set per environment, never in the file: `GEOAPIFY_API_KEY`
  (places), `VIATOR_API_KEY` (experiences), `TICKETMASTER_API_KEY` and
  `SKIDDLE_API_KEY` (events).
- There is no D1 binding. Nothing in the Worker used it. Saved spots and
  preferences go to Supabase, set up in [#170](https://github.com/Lucaas27/sidequest-app/issues/170).
- `MIN_BUILD` and `LATEST_BUILD`: supported app build thresholds (plain worker variables)
- `UPDATE_MESSAGE`: optional copy shown in update prompts
- `STORE_URL`: TestFlight or app store destination shown by the update button

## API protection

What each route needs, and how often it can be called:

| Routes | Limited by | Limit |
|---|---|---|
| `/v1/activities`, `/v1/activities/:id`, `/v1/places/reverse` (GET) | caller address (`CF-Connecting-IP`) | 60 per minute |
| `/v1/me` and everything under it | caller address first, then the signed-in account | 60 per minute per address, 30 per minute per account |
| `/v1/health`, `/v1/config` | not limited | none |

- Over the limit the Worker answers `429` with `Retry-After: 60` and the error code `rate_limited`.
- On `/v1/me` the address limit runs before the token is checked, so a flood of bad tokens is stopped early. The account limit runs after the token is valid, so one account cannot flood the routes by moving between addresses.
- Public search needs no sign-in. Anyone can call it, within the address limit.
- `/v1/me` routes check a Supabase sign-in token. A request without a valid one gets `401`, or `503` when the Supabase address is not set.
- The limits use Cloudflare's rate limit bindings `RATE_LIMIT_PUBLIC` and `RATE_LIMIT_ACCOUNT` (each environment has its own namespace). They are not counted in KV. If a binding is missing or fails, the request goes through.
- The address and account id are only given to the limiter. They are never logged or returned.
- There is no device attestation: no App Attest and no Play Integrity. A valid token proves a signed-in account. It does not prove the request came from the real Sidequest app, and someone can call the API with their own tool.

## Alerts

A check runs every 15 minutes (cron `*/15 * * * *`). If something is wrong, it sends one message to a private webhook (a web address that accepts messages, such as a Slack or Discord channel). The message has both `text` and `content` fields, so either kind works. Each problem is reported at most once an hour.

| Alert | What it means | What to check |
|---|---|---|
| `<provider> has been failing for N minutes` | The provider has failed since at least 30 minutes ago and has not had a good answer since. | `GET /v1/health` for the provider's `breaker`. Read the logs (`npx wrangler tail --env staging`) for its `sources` status. Check the provider's status page and that its key is still valid. |
| `<provider> has used N of M requests today` | The provider used more than 80% of today's allowance (UTC day). Counts are approximate. | `quota` in `/v1/health`. Look for a burst of traffic or a loop. Raise the limit with the provider or wait for the new UTC day. |

Providers without a key are not checked. With no webhook set, the check logs `alerts not configured` and sends nothing. If the webhook fails, only its HTTP status is logged (never the address), and it is tried again on the next run.

Set the secret once per environment:

```bash
npx wrangler secret put ALERT_WEBHOOK_URL --env staging
npx wrangler secret put ALERT_WEBHOOK_URL --env production
```

The code is in `src/monitor.ts`.

## Deploy

Real deployment is an owner step, tracked in #112. Nothing here creates or pays
for anything on its own. All commands run from `backend/` after `npm ci`.

### 1. Log in and create the KV namespaces (once)

```bash
npx wrangler login                                   # opens a browser to link your Cloudflare account
npx wrangler kv namespace create CACHE --env staging       # prints an id for staging
npx wrangler kv namespace create CACHE --env production    # prints a different id for production
```

Each command creates an empty key-value store in your account (KV has a free
tier; check Cloudflare's pricing page). Copy the 32-character `id` it prints.

### 2. Give GitHub the settings

Create an API token in the Cloudflare dashboard (My Profile, API Tokens, template
*Edit Cloudflare Workers*) and find your account id on the Workers overview page.

```bash
gh secret set CLOUDFLARE_API_TOKEN            # paste the token when asked (a credential: stays a secret)
gh secret set CLOUDFLARE_ACCOUNT_ID           # paste the account id
gh variable set KV_NAMESPACE_ID_STAGING --body <staging-id>        # ids are not credentials
gh variable set KV_NAMESPACE_ID_PRODUCTION --body <production-id>
```

### 3. Set the Worker secrets (once per environment)

Each command asks you to paste the key, then stores it on the Worker. Do all four,
for staging and again for production (use separate keys if the provider allows):

```bash
for name in GEOAPIFY_API_KEY VIATOR_API_KEY TICKETMASTER_API_KEY SKIDDLE_API_KEY; do
  npx wrangler secret put "$name" --env staging
done
```

A provider without a key is skipped by the Worker, so the others still answer.
For sign-up steps, which key to copy and a safe check per provider, follow
[docs/setup/PROVIDERS.md](../docs/setup/PROVIDERS.md).
Secret values never go in Git, the workflow or this file (see `docs/SECRETS.md`).

### 4. Check your setup before deploying

```bash
export CLOUDFLARE_API_TOKEN=... CLOUDFLARE_ACCOUNT_ID=... KV_NAMESPACE_ID_STAGING=<id>
npm run deploy:config -- staging --check
```

It lists every missing or malformed setting and exits non-zero. It deploys
nothing and never prints a value.

### 5. Deploy staging and check the URL

Push to `main` (touching `backend/`) or run the workflow by hand. The workflow
`.github/workflows/deploy-backend.yml` then:

1. **Skips with a warning** if the Cloudflare secrets are missing. The run is
   green but the summary says "Deploy skipped": nothing is live. A green run
   without a "Deployed ..." line in the summary is not a deployment.
2. **Fails** if a KV id for that environment is missing or malformed ("Deploy
   could not run").
3. Runs `backend/checks.sh`, generates `wrangler.generated.toml`, runs
   `wrangler deploy --config wrangler.generated.toml --env <environment>`, then
   smoke-tests `GET /v1/health` on the printed workers.dev URL (retries for about
   25 seconds; any answer other than `200` fails).

Check it yourself:

```bash
bash scripts/smoke-health.sh https://sidequest-api-staging.<subdomain>.workers.dev
curl -s "https://sidequest-api-staging.<subdomain>.workers.dev/v1/health"
```

### 6. Prepare production

Repeat steps 3 (with `--env production`) and 4 (with `KV_NAMESPACE_ID_PRODUCTION`,
target `production --check`). Then in the Actions tab choose *Deploy backend*,
*Run workflow*, `environment` = `production`. It fails unless started from `main`.
Pull requests and forks never reach the secrets: the workflow has no
`pull_request` trigger. Normal CI (`backend` job) needs no keys.

Manual deploy, only if the workflow is unavailable (same variables exported):
`npm run deploy:config -- staging && npx wrangler deploy --config wrangler.generated.toml --env staging`.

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

Use `--env staging` for staging. Rolling back the code does not undo KV changes.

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

## Logs

Every request writes one JSON line, for example
`{"method":"GET","route":"/v1/activities","status":200,"durationMs":84,"rateLimited":false,"sources":{"viator":"ok","skiddle":"degraded"}}`.
A request that crashes is logged with status 500. The line holds no query
string, coordinates, search words, headers, address, token, user id or key. Ids in
paths show as `:id` and unknown paths as `other`. The code is in `src/log.ts`.

To read the lines:

- Dashboard: Cloudflare, Workers & Pages, the Worker, then Observability (or Logs).
  `[observability] enabled = true` in `wrangler.toml` turns this on, within the free allowance.
- Live in a terminal: `npx wrangler tail --env staging` (or `--env production`).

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

## Saved spots routes

`GET /v1/me/saved`, `PUT /v1/me/saved/{id}` and `DELETE /v1/me/saved/{id}` store a signed-in person's saved spots in Supabase. The Worker forwards the caller's own token and the public `SUPABASE_PUBLISHABLE_KEY`, so row level security keeps accounts apart. No service-role key is used. Set `SUPABASE_PUBLISHABLE_KEY_STAGING` and `SUPABASE_PUBLISHABLE_KEY_PRODUCTION` as repository variables; the deploy fills them in. Without the key these routes answer 503 `sync_not_configured` and the rest of the API works.

## Preferences routes

`DELETE /v1/me` deletes the signed-in person's saved spots, preferences and sign-in identity by calling the database function `delete_my_account` with the caller's own token, and answers `204` with no body. It answers `401` without a valid token, `503` `sync_not_configured` when Supabase is not set up, and `502` on a database failure. The database file `supabase/migrations/20261217000002_delete_my_account.sql` must be applied first. `GET /v1/me` still answers `{ "signedIn": true }`.

`GET /v1/me/preferences` answers `{ "preferences": null }` when nothing was saved yet, otherwise the stored preferences and `changedAt`. `PUT /v1/me/preferences` takes `{ preferences, changedAt }` and answers the stored row, which is the newer one when your change was older. Preferences are one set per account, so the last change wins for the whole set.

## Sync errors

| Status | Code | Meaning |
|---|---|---|
| 400 | `bad_request` | Bad id, body or `changedAt` (missing or in the future). The app does not retry. |
| 401 | `unauthorized` | No token, or the token was not accepted. |
| 405 | `method_not_allowed` | Wrong method for the route. |
| 429 | rate limit | Too many requests from this address or account. |
| 502 | `internal` | The database failed or the tables are missing. No database text is returned. |
| 503 | `sync_not_configured` | `SUPABASE_URL` or `SUPABASE_PUBLISHABLE_KEY` is not set for this environment. |

The app treats 404, 501 and 503 as "sync not available" and keeps data on the phone.

## Turning on sync

1. Run the files in `supabase/migrations/` in order in the Supabase SQL editor and check row access is on. Steps: `docs/setup/SUPABASE.md`, "Turn on sync".
2. Set the repository variables `SUPABASE_URL_STAGING`, `SUPABASE_URL_PRODUCTION`, `SUPABASE_PUBLISHABLE_KEY_STAGING` and `SUPABASE_PUBLISHABLE_KEY_PRODUCTION`. They are public settings. No secret or service-role key is used.
3. Deploy the Worker before the app. The app works against a Worker without the routes (it stays local), and the Worker works with an app that does not sync.
