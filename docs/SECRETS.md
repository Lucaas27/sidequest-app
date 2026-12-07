# Secrets

No key, token, certificate or keystore is ever committed. Gitleaks enforces this
(see "Scanning" below). If a secret leaks, **rotate it**. Deleting it from git
history is not enough: GitHub caches, forks and clones keep the old value.

## Where each secret lives

| Secret | Lives in | Rotate by |
|---|---|---|
| Google Maps API key | Local: `MAPS_API_KEY` in `~/.gradle/gradle.properties` or the shell environment, passed with `--dart-define`. CI/release: GitHub secret `MAPS_API_KEY` | Google Cloud Console > APIs & Services > Credentials: create a new key with the same restrictions, update the three places above, then delete the old key |
| Firebase config (`google-services.json`, `GoogleService-Info.plist`) | Local untracked files, or a GitHub secret for release builds | Firebase console: re-download the config after rotating the linked API key in Google Cloud Console; restrict the key by app |
| Cloudflare API token | Worker secret (`wrangler secret put <NAME>`) and a GitHub secret for deploys. Never in `wrangler.toml` | Cloudflare dashboard > My Profile > API Tokens: roll the token, then run `wrangler secret put` and update the GitHub secret |
| App Store Connect API key (`AuthKey_<id>.p8`, key id, issuer id) | GitHub secrets only. Local copy outside the repo | App Store Connect > Users and Access > Integrations: revoke the key, create a new one, update the GitHub secrets |
| Android upload keystore and its passwords | GitHub secrets (base64 keystore, passwords). Local copy outside the repo, with a backup | Request an upload key reset in Play Console, create a new keystore, update the GitHub secrets |
| iOS signing certificate and provisioning profile | GitHub secrets. Local copy in the keychain | Apple Developer account: revoke the certificate, create a new one, regenerate the profile, update the GitHub secrets |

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
  Firebase config files, Cloudflare tokens, App Store Connect keys and keystores.
  Allowlist a path only if it holds a fake value, and put a comment on the entry.
- **Full history scan:** `gitleaks git --redact --config .gitleaks.toml .`
- A finding in CI means rotate, then fix. Do not add an allowlist entry for a
  real secret.
