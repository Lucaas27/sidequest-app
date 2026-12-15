# Private web preview

Each push to `main` builds the web app on staging data and publishes it to
`https://sidequest-preview.lucasgomes.dev`. Only you can open it: Cloudflare
Access asks you to sign in first.

## What is already set up

- `sidequest-preview.lucasgomes.dev` is the Custom Domain of the
  `sidequest-preview` Worker in Cloudflare. It covers that exact address only.
- An Access application for that address lets only the owner in. Signed out, every
  page (including `/v1/activities`) sends you to the
  `lucasggomees.cloudflareaccess.com` sign-in page.
- The `workers.dev` address and per-version preview addresses are off.

The address and the Access team are written into the repository
(`backend/wrangler.preview.toml`, `backend/scripts/preview-access.ts` and the
workflow). They are not secrets, so there are no GitHub variables to set.

Do not add a Worker Route, a DNS record or another address for the preview. The
deploy keeps the existing Custom Domain as it is.

## What each run does

1. Builds the web app so it calls the API on the preview address.
2. Checks that the deploy config targets only the preview Custom Domain and the
   staging API.
3. Checks, signed out, that `/` and `/v1/health` send you to the Access sign-in.
4. Only then uploads the new version.
5. Checks `/`, `/v1/health` and `/v1/activities` the same way again.

If step 2 or 3 fails, nothing is uploaded.

The run uses the GitHub secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`,
the same ones the backend deploy uses. The token must be allowed to deploy Workers
and to manage Workers Custom Domains on `lucasgomes.dev`. If the secrets are
missing, the run stays green, publishes nothing and says so.

## Reading the run summary

GitHub > **Actions** > **Web preview** > the run > "Publish private preview":

- **deployed**: the address, the commit, and the Access check results.
- **blocked, not deployed**: the secrets are missing, the config check failed, or
  Access did not answer with its sign-in page. The reason is listed.
- **DEPLOYED, ACCESS NOT CONFIRMED** (red): the upload finished, but the check
  afterwards failed. Open Zero Trust and check the application at once.

## The same checks from your computer

From `backend/` (they print only status lines):

```bash
node scripts/preview-access.ts target
node scripts/preview-access.ts check / /v1/health /v1/activities
```

## What the preview talks to

The preview Worker serves the web app and passes `/v1/*` to the **staging** API
only (`sidequest-api-staging`). It has no link to production. No Supabase settings
or keys are used, so sign-in is not shown in the preview.

## Take the preview offline

Cloudflare dashboard > **Workers & Pages** > `sidequest-preview` > **Settings** >
**Domains & Routes**, and remove the Custom Domain. Runs after that fail the
Access check and publish nothing until it is added back.
