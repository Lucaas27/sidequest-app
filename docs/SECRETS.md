# Secrets

No key, token, certificate or keystore is ever committed. Gitleaks enforces this
(see "Scanning" below). If a secret leaks, **rotate it**. Deleting it from git
history is not enough: GitHub caches, forks and clones keep the old value.

## Where each secret lives

| Secret | Lives in | Rotate by |
|---|---|---|
| Cloudflare API token | Worker secret (`wrangler secret put <NAME>`) and a GitHub secret for deploys. Never in `wrangler.toml` | Cloudflare dashboard > My Profile > API Tokens: roll the token, then run `wrangler secret put` and update the GitHub secret |
| Viator API key (`VIATOR_API_KEY`) | Worker secret per environment (`npx wrangler secret put VIATOR_API_KEY --env staging`). Local: `backend/.dev.vars` (ignored). Never in `wrangler.toml` | Create a new key in the Viator partner dashboard, run `secret put` with the same name, then revoke the old key. See [setup/PROVIDERS.md](setup/PROVIDERS.md) |
| Ticketmaster Consumer Key (`TICKETMASTER_API_KEY`) | Worker secret per environment. Local: `backend/.dev.vars` | Ticketmaster developer portal > My Apps: reset the Consumer Key, run `secret put` with the same name. See [setup/PROVIDERS.md](setup/PROVIDERS.md) |
| Skiddle API key (`SKIDDLE_API_KEY`) | Worker secret per environment. Local: `backend/.dev.vars` | Ask Skiddle for a new key from your account's API area, run `secret put` with the same name, then drop the old key. See [setup/PROVIDERS.md](setup/PROVIDERS.md) |
| Geoapify API key (`GEOAPIFY_API_KEY`) | Worker secret per environment. Local: `backend/.dev.vars` | Geoapify project page: create a new key, run `secret put` with the same name, then delete the old key. See [setup/PROVIDERS.md](setup/PROVIDERS.md) |
| Alert webhook (`ALERT_WEBHOOK_URL`) | Worker secret per environment (`npx wrangler secret put ALERT_WEBHOOK_URL --env staging`). Optional: without it no alerts are sent. Never in `wrangler.toml` | Create a new webhook in the chat tool, run `secret put` with the same name, then delete the old webhook. See the Alerts section of [backend/README.md](../backend/README.md) |
| App Store Connect API key (`AuthKey_<id>.p8`, key id, issuer id) | GitHub secrets only. Local copy outside the repo | App Store Connect > Users and Access > Integrations: revoke the key, create a new one, update the GitHub secrets |
| Android upload keystore and its passwords | GitHub secrets (base64 keystore, passwords). Local copy outside the repo, with a backup | Request an upload key reset in Play Console, create a new keystore, update the GitHub secrets |
| iOS signing certificate and provisioning profile | GitHub secrets. Local copy in the keychain | Apple Developer account: revoke the certificate, create a new one, regenerate the profile, update the GitHub secrets |
| Supabase database password (development project) | Password manager only. Never in the repo | Supabase dashboard > Project Settings > Database: reset the password, then update the password manager |
| Supabase service-role or secret key | Nowhere in the app or repo. Only if a later task needs it: a Worker secret or GitHub secret. Never logged | Supabase dashboard > Project Settings > API Keys: create a new secret key, update the Worker or GitHub secret, then delete the old key |
| Supabase publishable key (public, but kept out of git) | Ignored `config/staging.json` or `config/production.json`, passed with `--dart-define-from-file` | Supabase dashboard > Project Settings > API Keys: create a new publishable key, update the ignored config, rebuild, then delete the old key |
| Supabase publishable key for the Worker (public config, not a secret) | Repository variables `SUPABASE_PUBLISHABLE_KEY_STAGING` and `SUPABASE_PUBLISHABLE_KEY_PRODUCTION`; the deploy writes it into the Worker as a plain var. Deploy refuses a secret-looking value | Same as the row above, then update the variables and redeploy |
| Supabase project URL and JWKS URL (public, not secrets) | Project URL in the same ignored config. JWKS URL as a Worker var | Change only if the project is replaced. Setup guide: [setup/SUPABASE.md](setup/SUPABASE.md) |

The private web preview adds no secret. Its deploy uses the same
`CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` GitHub secrets as the backend
deploy. Its address and Access team are checked in, so there are no GitHub
variables for it (no `PREVIEW_URL`). See [setup/WEB_PREVIEW.md](setup/WEB_PREVIEW.md).

The map has no key and no secret. It is MapLibre with free OpenFreeMap tiles,
and the OpenFreeMap and OpenStreetMap credit line must stay visible on it.

Local untracked files must be covered by `.gitignore`. Check with
`git check-ignore -v <file>` before you create one.

## If you think a secret leaked

1. Rotate it first (table above). Treat it as public from the moment it was pushed.
2. Check the provider's usage logs for the old value.
3. Remove it from the repository. A history rewrite is optional and needs the
   owner's decision. Rotation is the fix.
4. Say in the PR or issue which secret was rotated. Never paste the value.

## Scanning

- **CI:** the `secret-scan` job in `.github/workflows/ci.yml` runs Gitleaks on the
  commits of every push and pull request. Output is redacted.
- **Before each commit:** a tracked hook scans staged changes. Install Gitleaks
  (`brew install gitleaks`), then run once per clone:

  ```bash
  git config core.hooksPath scripts/hooks
  ```

- **Config:** `.gitleaks.toml` extends the default rules and adds Google API keys,
  Cloudflare tokens, App Store Connect keys and keystores.
  Allowlist a path only if it holds a fake value, and put a comment on the entry.
- **Full history scan:** `gitleaks git --redact --config .gitleaks.toml .`
- A finding in CI means rotate, then fix. Do not add an allowlist entry for a
  real secret.
