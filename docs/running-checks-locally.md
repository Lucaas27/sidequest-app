# Running the checks by hand

Use this when GitHub Actions can't run (budget used up). Each block is the same
check CI runs. Run them from the repo root, in order. Each must finish with no
error.

## 1. App and backend checks (CI jobs `analyze-and-test` and `backend`)

```bash
flutter pub get
FACTORY_PYTHON=/opt/homebrew/bin/python3.13 bash factory/checks.sh
```

This runs format, analyze, all Flutter tests (including the iPhone-size screenshot
tests), the backend checks (install, typecheck, lint, Worker tests) and the factory
tests. It ends without an error when everything passes. It fails if it leaves any
file changed.

The iPhone-size screenshots are in `build/ios_screens/<device>/`. To open them:

```bash
open build/ios_screens
```

Backend only, if you want it on its own:

```bash
bash backend/checks.sh
```

The backend deploy config check (`node backend/scripts/deploy-config.ts <env> --check`)
needs the Cloudflare account secrets and only matters when deploying, so it isn't
part of the pull request checks.

## 2. Secret scan (CI job `secret-scan`)

Install once: `brew install gitleaks`. Then:

```bash
git fetch origin main
gitleaks git --redact --no-banner --config .gitleaks.toml --log-opts="origin/main..HEAD" .
```

It should print `no leaks found`.

## 3. Optional: iOS Simulator checks (not in CI)

On the Mac, with the simulators installed:

```bash
bash scripts/ios_sim_tests.sh --out ~/Desktop/ios_sim_screens
```

It boots each simulator, runs `integration_test/app_test.dart` with location
granted and denied, and saves screenshots to the folder you give it. This script
has not passed a full run yet, so treat a failure as something to report, not
as proof the app is broken.

## 4. Deploy the backend to staging by hand

Use this while GitHub Actions can't run the *Deploy backend* workflow. Staging
only: the provider keys exist for staging only. The workflow deploys from `main`
only, so do the same: be on an up-to-date `main`, not on a PR branch.

Set these in your shell first. Names only here; paste your own values. Don't
commit them or put them in a file in the repo.

- `CLOUDFLARE_API_TOKEN` (the Cloudflare API token, a secret)
- `CLOUDFLARE_ACCOUNT_ID`
- `KV_NAMESPACE_ID_STAGING` (the 32-character staging KV id, from the GitHub
  repository variable of the same name)

```bash
git checkout main && git pull
cd backend
npm ci
export WRANGLER_SEND_METRICS=false DO_NOT_TRACK=1
read -rs CLOUDFLARE_API_TOKEN && export CLOUDFLARE_API_TOKEN   # paste, press Enter; hidden
export CLOUDFLARE_ACCOUNT_ID=<account id>
export KV_NAMESPACE_ID_STAGING=<staging kv id>

bash checks.sh                                    # same checks as the workflow
npm run deploy:config -- staging --check          # setup is complete? prints no values
npm run deploy:config -- staging                  # writes wrangler.generated.toml (git-ignored)
npx wrangler deploy --config wrangler.generated.toml --env staging
```

Wrangler prints the live `workers.dev` URL. Check it:

```bash
bash scripts/smoke-health.sh https://sidequest-api-staging.lucasggomees.workers.dev
curl -s https://sidequest-api-staging.lucasggomees.workers.dev/v1/health
```

`smoke-health.sh` must print `health ok: 200`. If wrangler fails with a login or
permission error, the token is wrong or lacks *Edit Cloudflare Workers*. Clean up
afterwards: `rm -f wrangler.generated.toml` and close the shell so the token goes
away. Worker secrets (provider keys) stay on the Worker between deploys, so you
don't set them again.
