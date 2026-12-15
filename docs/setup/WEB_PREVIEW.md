# Private web preview

Each push to `main` builds Sidequest as a web app and puts it at
`https://sidequest-preview.lucasgomes.dev`. You open it in your phone's browser,
with no install. Only you can get in: Cloudflare Access asks for your email and
sends you a sign-in code.

The preview uses **staging only**. Its activities come from the staging API
(`sidequest-api-staging`). It has no link to production and changes nothing
there.

## It is already set up

The one-time setup is done and working. On 2026-12-15 the **Web preview** run
49528035190 (commit `fe7d9ad`) deployed the preview, and its Access checks on
`/`, `/v1/health` and `/v1/activities` passed before and after the deploy. You
have opened it on your iPhone.

You do not need to do anything else. Keep the setup as it is: do not change the
Cloudflare token, the Access application, DNS or the Worker's Custom Domain.

## Open it on your phone

1. Open `https://sidequest-preview.lucasgomes.dev` in Safari or Chrome.
2. Cloudflare Access asks for your email. Type the email you allowed.
3. Access emails you a code. Type it in. You are taken to the app.

Access keeps you signed in for the session length set on the application. Then
it asks for a new code.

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
3. Checks, signed out, that `/` and `/v1/health` send you to the sign-in page of
   the exact Access team (`lucasggomees.cloudflareaccess.com`) for this address.
   Any other answer, including a redirect somewhere else, fails the run.
4. Only then uploads the new version.
5. Checks `/`, `/v1/health` and `/v1/activities` the same way again.

If step 2 or 3 fails, nothing is uploaded. If the deploy secrets are missing,
the run stays green, publishes nothing and says so. Every run also keeps the
web build for 3 days as the `web-preview` download (used by `scripts/preview/`).

A newer push cancels a run that is still going. You can also start a run by
hand: GitHub > **Actions** > **Web preview** > **Run workflow** on `main`.

## Reading the run summary

GitHub > **Actions** > **Web preview** > the run > "Publish private preview":

- **deployed**: the address, the commit, and the Access check results.
- **blocked, not deployed**: the secrets are missing, the config check failed, or
  Access did not answer with its sign-in page. The reason is listed.
- **DEPLOYED, ACCESS NOT CONFIRMED** (red): the upload finished, but the check
  afterwards failed. Open Zero Trust and check the application at once.

As long as runs say **deployed**, the token, the Access application and the
Custom Domain are all working. There is nothing to check by hand.

## What the preview talks to

The preview Worker (`backend/wrangler.preview.toml`) serves the web app and
passes `/v1/*` to the **staging** API only (`sidequest-api-staging`). A test
fails if it ever points at production. No Supabase settings or keys are used.

The address and the Access team are written into the repository. They are not
secrets, so there are no GitHub variables to set. There is no `PREVIEW_URL`
variable and no `workers.dev` address.

## Only if something breaks: what the setup is

Use this section only if a run stops saying **deployed**, to see which part to
put back. It describes the setup that works today. It is not a list of changes
to make.

### Deploy secrets

The preview uses the same two GitHub secrets as the backend deploy:
`CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`. No new secret is needed.
They are listed at GitHub > the repository > **Settings** > **Secrets and
variables** > **Actions**.

If the summary says the secrets are missing, add them back there. If the
**Deploy preview Worker** step fails with a permission error, the log names
what Cloudflare refused. Fix only that, on the token the deploy already uses.
Do not add permissions on a guess, and do not create a new token while deploys
work.

### Cloudflare Access

1. Cloudflare dashboard > **Zero Trust** > **Access** > **Applications**.
2. A **Self-hosted** application for the domain
   `sidequest-preview.lucasgomes.dev`, with no path.
3. Its policy: action **Allow**, include **Emails** with your email only.
4. **Settings** > **Authentication**: **One-time PIN** is on, so Access can
   email you a code.

### Custom Domain

The address is the Custom Domain of the `sidequest-preview` Worker:
**Workers & Pages** > `sidequest-preview` > **Settings** > **Domains & Routes**.
The deploy keeps it as it is. Do not add a Worker Route, a DNS record or
another address.

### Check it is still private

From `backend/` (these print only status lines, never a key):

```bash
node scripts/preview-access.ts target
node scripts/preview-access.ts check / /v1/health /v1/activities
```

Each `check` line should say `protected`. This script checks that the redirect
goes to the login page of the exact Access team for this address, as the
workflow does. A plain status code from another tool is not enough: a `302` can
point anywhere. A `200` means anyone can open the preview; fix Access at once.

## Take the preview offline

Cloudflare dashboard > **Workers & Pages** > `sidequest-preview` > **Settings** >
**Domains & Routes**, and remove the Custom Domain. Runs after that fail the
Access check and publish nothing until it is added back.
