# Supabase development project setup

Owner guide for [#170](https://github.com/Lucaas27/sidequest-app/issues/170). It walks you through making one **development** Supabase project for Sidequest's email account sign-in and, later, saved spots and preferences.

Sign-in (#96) and saved spot and preference sync (#97, #167) are built. This guide prepares the Supabase account. The sections "Turn on sync" and "What is kept after uninstall" at the end cover the last owner steps for sync.

Every value below is a placeholder such as `<project-ref>` or `<your publishable key>`. Never paste a real key into this file, an issue, a pull request or a chat. Every check here prints only a status code or a count, never a key.

## What you will end up with

| Value | What it is | Secret? | Where it goes |
|---|---|---|---|
| Project URL `https://<project-ref>.supabase.co` | Address of your project | No (public) | `config/*.json` for the app, once #96 adds the field |
| Publishable key `<your publishable key>` | Client key, safe in an app only with strict row policies | Public, but keep it out of git | Ignored `config/*.json` for the app |
| JWKS URL `https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json` | List of public keys the Worker uses to check sign-in tokens | No (public) | A Worker var (not a secret) |
| Service-role or secret key `<your secret key>` | Full access to the database, skips all row policies | **Yes** | **Nowhere in this project** (see step 8) |

## Steps

1. **Sign in.** Go to [supabase.com/dashboard](https://supabase.com/dashboard) and sign in with the account that owns Sidequest. Use a strong password and turn on two-step sign-in.

2. **Create a new project.** Choose **New project**, then:
   - Organization: your personal or Sidequest organization, on the **Free** plan. Do not add a card or any paid add-on. Check the [Supabase pricing page](https://supabase.com/pricing) first, because free-plan limits change (for example, free projects can pause when unused).
   - Name: something clearly marked as development, for example `sidequest-dev`.
   - Database password: let Supabase generate one and save it in your password manager. It is a secret. Do not put it in the repository.
   - Region: the one closest to your users.
   - Create the project and wait until the dashboard says it is ready.
   - Use a **separate project for production later**. Never reuse this one for real users.

3. **Note the project reference.** Open **Project Settings > General**. The *Project ID* (also called the project reference) is the short string in your URL. It is an identifier, not a credential. You will put it in `<project-ref>` below.

4. **Turn on email sign-in with a 6-digit code.** Open **Authentication > Sign In / Providers** (the older dashboard may call it *Providers* or *Settings*).
   - Open the **Email** provider and turn it on. Keep **Confirm email** on.
   - Leave **Allow anonymous sign-ins** off. Sidequest has no guest identity. People browse signed out and can create an account later from Profile.
   - Leave phone and social providers off for now.
   - Open **Authentication > Emails** (older dashboards: **Authentication > Email Templates**). Edit the **Magic Link** and **Confirm signup** templates so the message shows the code instead of a link. In the message body, use `{{ .Token }}`, for example: `Your Sidequest code is {{ .Token }}`. Remove the `{{ .ConfirmationURL }}` link from both templates, then save each one.
   - The app asks for the 6-digit code, so no link or redirect address is needed.
   - **Email limits.** Supabase's built-in email sender allows only a few emails per hour. That is fine for development. A custom email sender for release is a later owner decision. Rate-limit and CAPTCHA protection is handled in [#99](https://github.com/Lucaas27/sidequest-app/issues/99).

5. **Switch to asymmetric JWT signing keys.** Open **Project Settings > JWT Keys** (older dashboards: **Authentication > JWT Keys** or **Project Settings > API > JWT Settings**).
   - Choose **Migrate JWT secret** or **Create a new signing key**, and make an asymmetric key (ECC P-256 is the usual choice, RSA also works). Make it the **current** key.
   - Why: with asymmetric keys the Worker checks tokens using only the **public** key from the JWKS URL. The Worker then never holds a secret that could mint tokens. The old shared "legacy JWT secret" should not be used by Sidequest.
   - If the dashboard offers to revoke the legacy secret, wait until you have checked step 7, then do it.

6. **Find the project URL and the publishable key.** Open **Project Settings > API Keys** (older dashboards: **Project Settings > API**).
   - **Project URL** looks like `https://<project-ref>.supabase.co`.
   - **Publishable key** (starts with `sb_publishable_`; older projects call this the `anon` key). Copy it into your password manager or straight into the ignored config file in step 8. Do not paste it anywhere shared.
   - The same page shows a **Secret key** (`sb_secret_...`) or the **service_role** key. Do **not** copy it. You do not need it. See step 9.

7. **Build the JWKS URL and check it answers.** The URL is:

   ```text
   https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json
   ```

   Run this check. It prints only an HTTP status code and the number of public keys found. It does not print any key. Replace `<project-ref>` first.

   ```bash
   curl -sS -o /tmp/sidequest-jwks.json -w 'HTTP status: %{http_code}\n' \
     "https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json"
   grep -o "\"kty\"" /tmp/sidequest-jwks.json | wc -l | xargs echo "public keys found:"
   rm -f /tmp/sidequest-jwks.json
   ```

   Good result: `HTTP status: 200` and `public keys found: 1` or more. If the count is `0`, step 5 is not finished: the project has no asymmetric key yet. If you see `404`, check the project reference.
   - The file holds public keys only, but the command still deletes it and prints nothing from it, so nothing sensitive reaches your terminal history or screenshots.

8. **Store the values.** Only these three go anywhere in the project:
   - **App (publishable key and URL).** Add them to your ignored local `config/staging.json` (copy from `config/staging.json.example`) or `config/production.json`, which `.gitignore` already covers. The field names are decided when #96 adds the code; this guide does not add them to the examples. Check the file is ignored with `git check-ignore -v config/staging.json` before you put a value in it. Never put a real value in `config/dev.json` or any `.example` file, because they are tracked.
   - **Worker (JWKS URL).** It is not secret, so it can be a plain Worker var in `backend/wrangler.toml` (or the dashboard) once #99 adds the code. Use the development URL for staging and a different project's URL for production.
   - **Project URL and project reference** are also public identifiers, but keep them out of tracked files. Use placeholders in docs.

9. **Never use the service-role or secret key in Sidequest.**
   - It must **never** go in the app, the repository, a config file that is tracked, a log, a screenshot, an issue or a chat. Anything shipped in an app can be pulled out of it, and the key skips every row policy.
   - Sidequest does not need it. The app uses the publishable key plus the signed-in user's token. The Worker only checks tokens through the JWKS URL.
   - If a later task truly needs it, it would live only as a Worker secret (`wrangler secret put <NAME>`) or a GitHub secret, and you would be asked first.
   - If one ever leaks, rotate it at once (see [SECRETS.md](../SECRETS.md)).

10. **Record that you are done.** Comment on #170 with "Dev project created, email sign-in on with code templates, anonymous sign-ins off, asymmetric key on, JWKS check returned 200 with N keys." Do not include the project ref, URL or any key. The factory then marks the guide as followed and can start #96.

## Manual sign-in check

The automatic check after each staging deploy cannot sign in, because it has no inbox. Run this once yourself to see a real `200`.

1. Build the app with your ignored config, for example `flutter run --dart-define-from-file=config/staging.json`.
2. Open Profile, tap **Sign in or create account**, enter your email, then the 6-digit code from the email.
3. Get the access token from your own debug session. Put it in a shell variable without showing it, and run the check. It prints only the status code:

   ```bash
   read -rs TOKEN   # paste the token; nothing is shown
   curl -sS -o /dev/null -w 'HTTP status: %{http_code}\n' \
     -H "Authorization: Bearer $TOKEN" "https://<worker-url>/v1/me"
   unset TOKEN
   ```

   Good result: `HTTP status: 200`. `401` means the token was not accepted. `503` means the Worker has no Supabase address (check `SUPABASE_URL_STAGING`).
4. Do not paste the token, your email or any id into an issue or chat. Comment only "Manual sign-in check returned 200".

## Turn on sync

Sync is built but stays off until you do these steps. Until then the app keeps saved spots and preferences on the phone only, and the Worker answers `503 sync_not_configured` on the sync routes. Nothing breaks. None of the steps needs a secret key.

1. **Create the tables.** In the Supabase dashboard open **SQL Editor**. For each file in `supabase/migrations/`, oldest name first, open the file, copy all of it, paste it into a new query and press **Run**. Today there are two files, in this order: `20261217000001_saved_spots_and_preferences.sql`, then `20261217000002_delete_my_account.sql`. The second adds the step that lets a signed-in person delete their own account and data (nobody else's). Run each file once. If a later file is added, run only the new one. Never edit a file you already ran.
   - Do the development project first. Do production only after the checks below pass.
2. **Check row access is on.** Open **Table Editor**, pick `saved_spots`, then `user_preferences`. Each should show **RLS enabled**. If you see an "RLS disabled" warning, the file did not run in full: run it again on a fresh project, or ask for help before using it. Row access is what keeps one person's data away from everyone else.
3. **Give the Worker the public settings.** In the GitHub repository open **Settings > Secrets and variables > Actions > Variables** and set these repository **variables** (not secrets). They are public settings.
   - `SUPABASE_URL_STAGING` and `SUPABASE_URL_PRODUCTION`: the project URL from step 6 above.
   - `SUPABASE_PUBLISHABLE_KEY_STAGING` and `SUPABASE_PUBLISHABLE_KEY_PRODUCTION`: the publishable key from step 6. It starts with `sb_publishable_`. The deploy refuses a value that looks like a secret key.
   - Never use the secret or service-role key here.
4. **Deploy the Worker first, then the app.** A merge to `main` deploys staging when `backend/` changed. Production is deployed by hand (see `backend/README.md`). Install the new app only after the Worker is live. An older app with a newer Worker, or the reverse, still works: the app stays on the phone when the Worker says sync is not available.
5. **Build the app with the Supabase settings** (`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in the ignored config, plus `ACTIVITY_SOURCE=api` and `API_BASE_URL`). Sync runs only when the app uses the API and both Supabase settings are present.

### Check it with two test accounts (optional)

This shows that each account sees only its own saved spots. Make two test accounts with two email addresses you own. Sign in to each in the app and copy each access token from your own debug session. The script prints only status codes.

```bash
BASE="https://<worker-url>"
read -rs TOKEN_A   # paste account A's token; nothing is shown
read -rs TOKEN_B   # paste account B's token; nothing is shown
NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
code() { curl -sS -o /dev/null -w '%{http_code}' "$@"; }
echo "A saves a spot (want 200):     $(code -X PUT -H "Authorization: Bearer $TOKEN_A" -H 'Content-Type: application/json' -d "{\"snapshot\":{\"title\":\"Test\"},\"changedAt\":\"$NOW\"}" "$BASE/v1/me/saved/check-1")"
echo "A lists spots (want 200):       $(code -H "Authorization: Bearer $TOKEN_A" "$BASE/v1/me/saved")"
echo "B lists spots (want 200):       $(code -H "Authorization: Bearer $TOKEN_B" "$BASE/v1/me/saved")"
echo "No token (want 401):            $(code "$BASE/v1/me/saved")"
echo "B sees A's spot (want 0):       $(curl -sS -H "Authorization: Bearer $TOKEN_B" "$BASE/v1/me/saved" | grep -c 'check-1')"
echo "A removes it (want 200):        $(code -X DELETE -H "Authorization: Bearer $TOKEN_A" -H 'Content-Type: application/json' -d "{\"changedAt\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"}" "$BASE/v1/me/saved/check-1")"
unset TOKEN_A TOKEN_B
```

The "B sees A's spot" line prints a count, not the data. Codes mean: `401` token missing or not accepted, `503` the Worker has no Supabase URL or publishable key yet (step 3), `502` the database could not be reached or the tables are missing (step 1). Tokens last about an hour; if you get `401`, copy a fresh one. Do not paste tokens, emails or ids into an issue. Comment only the codes.

## What is kept after uninstall

- **Signed out:** saved spots and preferences live only on the phone. Deleting the app deletes them. They cannot be brought back on a new phone or on another device. There is no guest or anonymous account to recover them from, because Sidequest does not create one.
- **Signed in:** saved spots and preferences are also stored in your account. After you reinstall, or on a new phone, sign in with the same email and they come back.
- **Changes made while offline or signed out** wait on the phone and go up the next time you are signed in and online. If the app is deleted before that happens, those changes are lost.
- If you saved spots while signed out and then sign in, they go to the account you sign in to.
- Deleting an account and its data is a separate task (#110).

## Troubleshooting

- **JWKS shows 0 keys:** the asymmetric key is not the current key yet. Redo step 5.
- **Email provider or templates not found:** your dashboard layout may differ. Search the dashboard for "email".
- **Email arrives with a link, not a code:** the template still uses the link. Redo the template edits in step 4.
- **Project paused:** free projects pause when idle. Use **Restore project** in the dashboard before testing.
- **Pasted a key somewhere by mistake:** treat it as leaked. Rotate it, then say in the issue which key was rotated (never the value).

## Related

- [SECRETS.md](../SECRETS.md): where each secret lives and how to rotate it.
- [INFRASTRUCTURE.md](../INFRASTRUCTURE.md): how Supabase fits with the Worker and app.
- [CLOUD_MCP.md](../CLOUD_MCP.md): read-only MCP access to this development project.
- [Supabase email sign-in with a code](https://supabase.com/docs/guides/auth/auth-email-passwordless) and [JWT signing keys](https://supabase.com/docs/guides/auth/signing-keys).
