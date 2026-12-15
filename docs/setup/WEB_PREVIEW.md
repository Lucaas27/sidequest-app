# Private web preview

Each push to `main` builds Sidequest as a web app and puts it at
`https://sidequest-preview.lucasgomes.dev`. You can open it on your phone in
the browser, with no install. Only you can get in: Cloudflare Access asks for
your email and sends you a sign-in code.

The preview uses **staging only**. Its activities come from the staging API
(`sidequest-api-staging`). It has no link to production and changes nothing
there.

## Steps to do once

The address and the Access team (`lucasggomees.cloudflareaccess.com`) are
written into the repository. They are not secrets, so there are no GitHub
variables to set. There is no `PREVIEW_URL` variable and no `workers.dev`
address: the preview lives only at the address above.

### 1. Check the Cloudflare token can deploy Workers

The preview uses the same two GitHub secrets as the backend deploy:
`CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`. No new secrets are needed.

1. GitHub > the repository > **Settings** > **Secrets and variables** >
   **Actions**. Both secrets must be listed.
2. Cloudflare dashboard > **My Profile** > **API Tokens** > the token you use for
   deploys. It needs **Workers Scripts: Edit** on your account, and **Workers
   Routes: Edit** on the zone `lucasgomes.dev` (this lets it keep the preview's
   Custom Domain).

To check the token from your computer, paste it into the shell without showing
it, then ask Cloudflare for status codes only:

```bash
read -rs CLOUDFLARE_API_TOKEN; export CLOUDFLARE_API_TOKEN
export CLOUDFLARE_ACCOUNT_ID=<your account id>
curl -s -o /dev/null -w "Workers: %{http_code}\n" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  "https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/workers/scripts"
curl -s -o /dev/null -w "Custom Domains: %{http_code}\n" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  "https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/workers/domains"
```

Both lines should say `200`. A `403` means the token is missing a permission.

### 2. Allow only your email in Cloudflare Access

This was set up on 2026-12-15. Check it is still there, or set it up again if
it was removed.

1. Cloudflare dashboard > **Zero Trust** > **Access** > **Applications**.
2. There should be a **Self-hosted** application for the domain
   `sidequest-preview.lucasgomes.dev`, with no path. If not, add one with that
   domain.
3. Its policy: action **Allow**, include **Emails** with `<your email>` only.
   No other rules.
4. **Settings** > **Authentication**: **One-time PIN** is turned on, so Access
   can email you a code.

The preview must also be the Custom Domain of the `sidequest-preview` Worker:
**Workers & Pages** > `sidequest-preview` > **Settings** > **Domains & Routes**.
Do not add a Worker Route, a DNS record or another address. The deploy keeps
the existing Custom Domain as it is.

### 3. Run the workflow once

GitHub > **Actions** > **Web preview** > **Run workflow** on `main`. After that
it runs on every push to `main`. A newer push cancels a run that is still
going.

Open the run and the step "Publish private preview". The summary should say
**deployed**. See "Reading the run summary" below for the other answers.

### 4. Check the preview is private

From `backend/` (these print only status lines, never a key):

```bash
node scripts/preview-access.ts target
node scripts/preview-access.ts check / /v1/health /v1/activities
```

Each `check` line should say `protected` and `HTTP 302 redirect to the Access
login`. Without the scripts, this prints only the status code (expect `302`):

```bash
curl -s -o /dev/null -w "%{http_code}\n" https://sidequest-preview.lucasgomes.dev/
```

A `200` means anyone can open it. Fix Access (step 2) at once.

## Open it on your phone

1. Open `https://sidequest-preview.lucasgomes.dev` in Safari or Chrome.
2. Cloudflare Access asks for your email. Type the email you allowed in step 2.
3. Access emails you a code. Type it in. You are taken to the app.

Access keeps you signed in for the session length set on the application (24
hours by default). Then it asks for a new code.

Tip: in Safari, **Share** > **Add to Home Screen** gives you an icon for it.

### What to expect

- **Real map.** The map shows real streets (OpenFreeMap tiles), with the credit
  line at the bottom.
- **Staging activities.** Activities come from the staging API. If a provider
  key is not set on staging, that provider's activities are missing. See
  [PROVIDERS.md](PROVIDERS.md).
- **Accounts hidden.** The preview has no Supabase settings, so Profile shows no
  account section and you cannot sign in to a Sidequest account. Saved spots
  stay in that browser only.
- **Booking links** open the host's own site, as in the app.
- The web version can feel a little slower than the phone app. Touch feel and
  fonts can differ from the installed iPhone app.

## What each run does

1. Builds the web app so it calls the API on the preview address.
2. Checks that the deploy config targets only the preview Custom Domain and the
   staging API.
3. Checks, signed out, that `/` and `/v1/health` send you to the Access sign-in.
4. Only then uploads the new version.
5. Checks `/`, `/v1/health` and `/v1/activities` the same way again.

If step 2 or 3 fails, nothing is uploaded. If the secrets are missing, the run
stays green, publishes nothing and says so. Every run also keeps the web build
for 3 days as the `web-preview` download (used by `scripts/preview/`).

## Reading the run summary

GitHub > **Actions** > **Web preview** > the run > "Publish private preview":

- **deployed**: the address, the commit, and the Access check results.
- **blocked, not deployed**: the secrets are missing, the config check failed, or
  Access did not answer with its sign-in page. The reason is listed.
- **DEPLOYED, ACCESS NOT CONFIRMED** (red): the upload finished, but the check
  afterwards failed. Open Zero Trust and check the application at once.

## What the preview talks to

The preview Worker (`backend/wrangler.preview.toml`) serves the web app and
passes `/v1/*` to the **staging** API only (`sidequest-api-staging`). A test
fails if it ever points at production. No Supabase settings or keys are used.

## Take the preview offline

Cloudflare dashboard > **Workers & Pages** > `sidequest-preview` > **Settings** >
**Domains & Routes**, and remove the Custom Domain. Runs after that fail the
Access check and publish nothing until it is added back.
