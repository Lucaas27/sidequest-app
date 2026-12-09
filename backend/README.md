# Sidequest API (backend)

A Cloudflare Worker named `sidequest-api`. It serves the v1 contract in
[`openapi.yaml`](openapi.yaml). Today it implements `GET /v1/health`,
`GET /v1/places/reverse`, and activity search/detail routes.

## Requirements

- Node 24 (CI uses 24). Wrangler 4 and vitest run on it.
- A Cloudflare account is only needed to deploy. Local development needs none.

## Run locally

```bash
cd backend
npm ci
npm run dev          # wrangler dev, serves on http://localhost:8787
curl http://localhost:8787/v1/health
```

The local KV `CACHE` binding is simulated by Wrangler and starts empty.

## Local secrets

`wrangler dev` reads `backend/.dev.vars` (or `.dev.vars.<env>`). Both names are
gitignored at the repo root. Add any keys needed, one `NAME=value` per line:

```dotenv
GEOAPIFY_API_KEY=<your key>
VIATOR_API_KEY=<your key>
TICKETMASTER_API_KEY=<your key>
SKIDDLE_API_KEY=<your key>
```

Geoapify is needed for `GET /v1/places/reverse`. Activity search enables each
provider only when its key is configured. Tests never read this file or need a
key. Do not paste keys into code, tests, fixtures, logs or docs. See
[`docs/SECRETS.md`](../docs/SECRETS.md) for rotation guidance.

## Configuration

`wrangler.toml` declares `CACHE` (KV search cache and Viator destination cache)
and `API_VERSION`. It has separate staging and production Worker targets. The
deploy helper fills each environment's KV namespace ID from non-secret GitHub
variables into an ignored temporary config. D1 is intentionally absent: user
storage follows the [Supabase migration setup in #170](https://github.com/Lucaas27/sidequest-app/issues/170).

## Deploy

[`.github/workflows/deploy-backend.yml`](../.github/workflows/deploy-backend.yml)
deploys staging on backend changes to `main`, and production only when an owner
manually runs the workflow from `main` and selects `production`.

Before it deploys, the workflow validates GitHub Actions secrets
`CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`, plus repository variables
`CACHE_KV_ID_STAGING` and `CACHE_KV_ID_PRODUCTION`. Missing or invalid setup is a
failed run with a clear message; a green CI run alone never means the Worker is
live. Pull requests and forks never receive these values.

After deployment, the workflow uses the workers.dev URL Wrangler reports and
runs `scripts/smoke-health.sh`. It retries for about 25 seconds and fails unless
`GET /v1/health` returns HTTP 200.

## First-time Cloudflare setup

Run these commands from the repository root. They create two separate KV
namespaces and print their IDs. They do not deploy the Worker or create paid
resources. KV use may still count against account limits or billing.

```bash
cd backend
npx wrangler kv namespace create sidequest-cache-staging
npx wrangler kv namespace create sidequest-cache-production
```

In GitHub, open **Settings → Secrets and variables → Actions → Variables → New
repository variable**. Add `CACHE_KV_ID_STAGING` with the staging ID and
`CACHE_KV_ID_PRODUCTION` with the production ID. IDs identify resources but are
not credentials; keep the two values separate. To set them with GitHub CLI after
copying each returned ID when prompted, run:

```bash
read -r -p 'Staging KV namespace ID: ' CACHE_KV_ID_STAGING
read -r -p 'Production KV namespace ID: ' CACHE_KV_ID_PRODUCTION
gh variable set CACHE_KV_ID_STAGING --body "$CACHE_KV_ID_STAGING"
gh variable set CACHE_KV_ID_PRODUCTION --body "$CACHE_KV_ID_PRODUCTION"
```

Add GitHub Actions secrets `CLOUDFLARE_API_TOKEN` and
`CLOUDFLARE_ACCOUNT_ID`. Create a Cloudflare API token scoped to this account
with permission to deploy Workers and edit the Worker's KV namespaces. Save the
token as the first secret and the account ID as the second. The workflow reads
them without printing them. `gh secret set CLOUDFLARE_API_TOKEN` prompts for the
token without putting it in shell history; then set the account ID with
`gh secret set CLOUDFLARE_ACCOUNT_ID --body "$CLOUDFLARE_ACCOUNT_ID"` after
reading the ID into a shell variable:

```bash
read -r -p 'Cloudflare account ID: ' CLOUDFLARE_ACCOUNT_ID
gh secret set CLOUDFLARE_ACCOUNT_ID --body "$CLOUDFLARE_ACCOUNT_ID"
```

Set provider keys as Worker secrets in the matching environment. Obtain each
key from that provider, and omit a provider you are not enabling. Wrangler
prompts for the value, so it does not go in shell history:

```bash
cd backend
npx wrangler secret put GEOAPIFY_API_KEY --env staging
npx wrangler secret put VIATOR_API_KEY --env staging
npx wrangler secret put TICKETMASTER_API_KEY --env staging
npx wrangler secret put SKIDDLE_API_KEY --env staging
npx wrangler secret put GEOAPIFY_API_KEY --env production
npx wrangler secret put VIATOR_API_KEY --env production
npx wrangler secret put TICKETMASTER_API_KEY --env production
npx wrangler secret put SKIDDLE_API_KEY --env production
```

Once both KV IDs and Cloudflare secrets are configured, push a backend change to
`main` to deploy staging. Or open **Actions → Deploy backend**, run it from
`main`, and select `staging`. The workflow validates setup, runs backend checks,
deploys, then checks the health URL Wrangler prints. Open that `workers.dev`
URL followed by `/v1/health`; expect HTTP 200 and a JSON health response.
You can also start staging from a terminal with
`gh workflow run deploy-backend.yml -f environment=staging`.
Run the health check yourself with the exact staging URL from the workflow:

```bash
bash backend/scripts/smoke-health.sh https://sidequest-api-staging.<subdomain>.workers.dev
```

Prepare production after staging behaves as expected: confirm the production KV
ID and the production secrets for each enabled provider are configured separately. Then
manually run the workflow from `main` and select `production`. Production
deployment is an explicit owner action.
From a terminal, start it with `gh workflow run deploy-backend.yml -f environment=production`.
The actual account deployment and live URL check are owner checks tracked by
[#112](https://github.com/Lucaas27/sidequest-app/issues/112); this change does
not provision resources or deploy for you.

## Rollback

Each deploy creates a Worker version. These commands list versions, roll back
the selected environment, confirm the active deployment, then smoke-check it.
Replace `<version-id>` with the previous version shown by the list command.

```bash
cd backend
npx wrangler deployments list --env staging
npx wrangler versions list --env staging
npx wrangler rollback <version-id> --env staging -m "rollback: <reason>" -y
npx wrangler deployments list --env staging
bash scripts/smoke-health.sh https://sidequest-api-staging.<subdomain>.workers.dev
```

Use `--env production` and the production workers.dev URL to roll back
production. Rollback changes Worker code and configuration, not KV data. Because
the workflow deploys current `main`, fix the cause there or revert the bad commit
so a later staging deployment does not restore it.

## Checks

```bash
bash backend/checks.sh
```

It runs `npm ci`, typecheck, the strict-flags lint pass and vitest inside the
Workers runtime. It makes no network calls beyond `npm ci`, and fails if the run
changes git status. Lint is TypeScript with strict compiler flags; ESLint is not
approved for this repo.
