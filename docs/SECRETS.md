# Secrets

No key, token, certificate or keystore is ever committed. Gitleaks enforces this
(see "Scanning" below). If a secret leaks, **rotate it**. Deleting it from git
history is not enough: GitHub caches, forks and clones keep the old value.

## Where each secret lives

| Secret | Lives in | Rotate by |
|---|---|---|
| Google Maps API key | Optional restricted app configuration, supplied locally as described in [Maps key setup](MAPS_API_KEY.md). An empty value uses the fallback map. | Google Cloud Console > APIs & Services > Credentials: replace the restricted key and update local configuration. App configuration is inspectable, so restrict its use. |
| Cloudflare API token | GitHub Actions secret for deployment, or a local environment variable for authorized manual use. Never in `wrangler.toml`. | Cloudflare dashboard > My Profile > API Tokens: roll the token and update the places that use it. |
| Activity provider keys | Worker secrets; local development values stay in ignored files as described in the [backend guide](../backend/README.md). | Rotate with the relevant provider and update the Worker secret and any local copy. |
| iOS signing material | Managed locally by Xcode and the personal team; the local signing configuration is ignored. See [Release builds](RELEASE.md). | Revoke and replace compromised signing material through Apple and Xcode. |

Firebase is not the approved identity or user-data solution. Supabase setup is
tracked in [#170](https://github.com/Lucaas27/sidequest-app/issues/170); its
privileged keys must stay server-side. App Store Connect and Android signing
are not needed for the current free iPhone installation route.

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
