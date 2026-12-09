# Sidequest API (backend)

A Cloudflare Worker named `sidequest-api`. It serves the v1 contract in
[`openapi.yaml`](openapi.yaml) (design and provider mapping: issue #68). Today it
implements `GET /v1/health` and `GET /v1/places/reverse`, and answers `501` for the
other v1 routes until their jobs land. The Geoapify adapter (places search and reverse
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

## Deploy

Real deployment is an owner step, tracked in #112. Nothing here creates or pays
for anything on its own. Deployment commands run from `backend/` after `npm ci`.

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

## Provider accounts and staging checks

Run these provider setup and verification commands from `backend/` after `npm ci`. Set
providers up one at a time. The checks call the staging Worker with one small
search near central London; they can use provider quota. The search request contains
no credential. Do not run them until the account owner has approved the provider's
terms and any spending. The generic `/v1/health` route only confirms that the Worker
responds; it does not contact providers. A successful search response reports each
source as `ok` (a live call succeeded), `cached` (a previous successful result was
used), `off` (no Worker key is configured or the provider is paused), or `degraded`
(the provider call failed). Only a source status of `ok` proves a live provider
response; `items` with that provider's `source` identify returned listings. A `200`
with an empty list is not proof that a provider returned data. A `503` means no
configured provider supplied usable data.

### Viator

- Read the [affiliate API overview](https://partnerresources.viator.com/travel-commerce/affiliate/),
  [access levels](https://partnerresources.viator.com/travel-commerce/levels-of-access/),
  and [technical guide](https://docs.viator.com/partner-api/technical/). Create an
  affiliate partner account for Basic Access; higher access requires approval, and
  certification is required before going live. Basic affiliate bookings redirect to
  Viator and may earn commission; do not choose merchant or booking access without
  owner approval.
- Before use, confirm partner qualification, exact access, current endpoint limits,
  commission/link requirements, mobile image and attribution rules, and how long
  product content may be cached. The technical guide currently asks partners to
  limit use to 30 requests per minute; endpoint allowances and overall traffic caps
  also apply.
- Set `VIATOR_API_KEY` for staging (Worker API credentials are separate from the
  Cloudflare deploy token):

  ```sh
  npx wrangler secret put VIATOR_API_KEY --env staging
  ```

- Check staging health, then search once. Replace the host with the staging
  `workers.dev` host shown by Wrangler; do not add a key to either URL:

  ```sh
  curl -fsS "$STAGING_URL/v1/health"
  curl -sS -w '\nHTTP %{http_code}\n' "$STAGING_URL/v1/activities?lat=51.5074&lng=-0.1278&radius_mi=5&q=London"
  ```

  In the second response, look for `sources.viator` and any `items[].source` equal
  to `viator`. `off`, `degraded`, HTTP 503, or no `ok` status is not a live success.
  `ok` with no Viator item means the call succeeded but found no matching listing.

### Ticketmaster

- Register an app in the [developer portal](https://developer.ticketmaster.com/),
  then use the [Discovery API getting-started guide](https://developer.ticketmaster.com/products-and-docs/apis/getting-started/)
  and [event search reference](https://developer.ticketmaster.com/products-and-docs/apis/discovery/v2/).
  Public Discovery access is available after registration; higher quotas are reviewed
  case by case. The portal currently documents a default 5,000 calls/day and
  2 requests/second (some portal pages state 5 requests/second; verify the account's
  actual response headers and quota before increasing use).
- Review the [Partner API terms](https://developer.ticketmaster.com/support/terms-of-use/partner/)
  and branding guidance before display. Confirm permitted mobile presentation,
  event-content cache duration (terms say only reasonable periods), links, image
  usage, and whether the current app use is allowed. The search must remain on the
  Worker; never expose the query-string key in a mobile app.
- Add `TICKETMASTER_API_KEY` to staging:

  ```sh
  npx wrangler secret put TICKETMASTER_API_KEY --env staging
  ```

- Run the same key-free staging health and search checks:

  ```sh
  curl -fsS "$STAGING_URL/v1/health"
  curl -sS -w '\nHTTP %{http_code}\n' "$STAGING_URL/v1/activities?lat=51.5074&lng=-0.1278&radius_mi=5&q=London"
  ```

  Check `sources.ticketmaster` and `items[].source`. Only `ok` means a live response;
  `off` means no configured key, `degraded` means the call failed, and no matching
  Ticketmaster item means the successful search returned no listing.

### Skiddle

- Read [Skiddle's API page](https://www.skiddle.com/api/), [API key application and
  terms](https://www.skiddle.com/api/join.php), and its linked API-client guidelines
  before applying. A key requires an application. The published key terms expressly
  restrict API use to non-commercial purposes and say clicking Apply accepts those
  terms. They also require Skiddle name and logo credit and the unmodified event link.
  **Owner decision required before applying:** is Sidequest's intended use compatible
  with non-commercial use, and may the applicant accept those terms? Do not apply or
  install a key until answered. The published limits are changeable daily and hourly
  caps rather than a fixed public number; Skiddle may rate-limit or block excessive
  requests. Its guidance asks clients to cache results, identify the app with a
  stable User-Agent, and avoid parallel bursts. Confirm that the existing integration
  meets those requirements and that the event data, logo, links and caching are
  approved for mobile display.
- If and only if approved, set `SKIDDLE_API_KEY` in staging:

  ```sh
  npx wrangler secret put SKIDDLE_API_KEY --env staging
  ```

- Run a single staging check (do not repeat rapidly):

  ```sh
  curl -fsS "$STAGING_URL/v1/health"
  curl -sS -w '\nHTTP %{http_code}\n' "$STAGING_URL/v1/activities?lat=51.5074&lng=-0.1278&radius_mi=5&q=London"
  ```

  Check `sources.skiddle` and `items[].source`. `off` is not configured, `degraded`
  or HTTP 503 is unavailable, and only `ok` indicates a live response. An `ok`
  response without a Skiddle listing means no matching result, not an outage.

### Geoapify

- Create a project and key using the [Places API guide](https://apidocs.geoapify.com/docs/places/)
  and read the [Geoapify terms](https://www.geoapify.com/terms-and-conditions/).
  The Places documentation currently gives 3,000 free credits per day and charges
  one credit per 20 returned places; check the current plan and overage behavior
  before using it. Confirm mobile display, caching and redistribution rights, and
  required Geoapify and OpenStreetMap attribution. OpenStreetMap attribution is
  always required; Geoapify attribution is also required on its free plan.
- Add `GEOAPIFY_API_KEY` to staging:

  ```sh
  npx wrangler secret put GEOAPIFY_API_KEY --env staging
  ```

- Check the health route and the existing reverse-geocoding route using a public
  central London coordinate (the second command may consume provider quota):

  ```sh
  curl -fsS "$STAGING_URL/v1/health"
  curl -sS -w '\nHTTP %{http_code}\n' "$STAGING_URL/v1/places/reverse?lat=51.5074&lng=-0.1278"
  ```

  A JSON place result with HTTP 200 is a live successful response. HTTP 500 with
  “not configured” means the Worker secret is missing; HTTP 502 means Geoapify is
  unavailable or rejected the call. The health response alone never proves this.
  For Geoapify activity listings, use the shared activity search above and check
  `sources.geoapify` plus `items[].source`.

### Safe staging procedure

Set `STAGING_URL` in your shell to the staging Worker origin, for example
`https://sidequest-api-staging.<your-workers-subdomain>.workers.dev`. Do not put
credentials in this variable. `wrangler secret put` prompts for the value; paste it
directly into that prompt, never into a command, issue, chat, shell history, or file.
Wrangler secrets are configured separately per environment. Confirm a provider's
account approval and terms before setting its staging secret. Never run these checks
against production: production verification is tracked in #112. Never enable paid
usage or accept terms without the account owner's decision.

### Owner questions before account setup

- **Skiddle:** its API key application accepts terms limiting use to non-commercial
  purposes. Is Sidequest's intended use eligible, and may the applicant accept those
  terms? Until resolved, leave Skiddle unconfigured.
- **All providers:** confirm permission for the planned mobile display, required
  branding/attribution, data refresh and cache duration, and any affiliate disclosure
  or link requirements. Do not treat account creation, an HTTP health response, or an
  empty successful search as provider approval or verified real listings.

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
