# Private web preview: one-time setup (owner guide)

Each push to `main` builds the web app on staging data and publishes it to a
private address that only you can open. The address is a hostname on your own
domain, guarded by Cloudflare Access (it asks you to sign in first).

The preview is never published until Access already guards that hostname. The
workflow checks this before it uploads anything. If the check fails, nothing is
published and the run says **blocked**. There is no public fallback: the
`workers.dev` address and per-version preview addresses are turned off.

You do this setup once, in the Cloudflare dashboard and in GitHub. Until it is
done, every run builds the app, keeps it as a download, and says the preview is
blocked because setup is missing.

## What you need

- A domain in your Cloudflare account (its DNS is run by Cloudflare).
- Cloudflare Zero Trust turned on (the free plan is enough).
- The GitHub secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`, which the
  backend deploy already uses.

## 1. Pick the hostname

Choose a name on your domain, for example `preview.<your-domain>`. Use it only for
this preview. Below it is written `<preview-host>`.

## 2. Make the hostname exist, with nothing behind it yet

Cloudflare dashboard > your domain > **DNS** > **Records** > **Add record**:

- Type: `AAAA`
- Name: the first part of `<preview-host>` (for example `preview`)
- IPv6 address: `100::` (a standard "nothing here" address)
- Proxy status: **Proxied** (orange cloud). This is required, or Access cannot
  guard it.

## 3. Put Access in front of it

Zero Trust dashboard > **Access** > **Applications** > **Add an application** >
**Self-hosted**:

- Application domain: `<preview-host>`, with the path left empty, so the whole
  hostname is covered (including `/v1/`).
- Policy: action **Allow**, include **Emails** with your own email address.
- Do not add a **Bypass** or **Service Auth** policy, and do not add other paths.

Save it. Then find your team domain: Zero Trust > **Settings** > **Team name and
domain**. It looks like `<team>.cloudflareaccess.com`.

## 4. Check that the empty hostname is guarded

From any computer, with no browser session:

```bash
curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' https://<preview-host>/
```

You should see `302` and an address that starts with
`https://<team>.cloudflareaccess.com/cdn-cgi/access/login/<preview-host>`.
Anything else (200, 404, 403, a timeout) means Access is not guarding the hostname
yet. The workflow would block the deploy in that case.

The same check the workflow runs, from `backend/` (prints only status lines):

```bash
PREVIEW_HOSTNAME=<preview-host> ACCESS_TEAM_DOMAIN=<team>.cloudflareaccess.com \
  node scripts/preview-access.ts check / /v1/health
```

## 5. Let the Cloudflare token add a route

The deploy adds a Worker route on `<preview-host>`. Cloudflare dashboard > **My
Profile** > **API Tokens** > edit the token used for `CLOUDFLARE_API_TOKEN`, and
make sure it has, besides what it has now:

- Zone > **Workers Routes** > Edit, for your domain
- Zone > **Zone** > Read, for your domain

The token value does not change, so the GitHub secret stays as it is.

## 6. Tell GitHub the hostname

GitHub > the repository > **Settings** > **Secrets and variables** > **Actions** >
**Variables** tab > **New repository variable**, twice:

| Name | Value |
|---|---|
| `PREVIEW_HOSTNAME` | `<preview-host>` (no `https://`, no slash) |
| `ACCESS_TEAM_DOMAIN` | `<team>.cloudflareaccess.com` |

These are not secrets. They appear in the run summary.

## 7. Run it

GitHub > **Actions** > **Web preview** > **Run workflow**. Open the run and read
the summary of the "Publish private preview" job:

- **deployed**: the address, the commit, and the Access check after the deploy for
  `/`, `/v1/health` and `/v1/activities`.
- **blocked, not deployed**: setup is missing, or Access did not answer with its
  login page. The reason is listed. Nothing was uploaded.
- **DEPLOYED, ACCESS NOT CONFIRMED** (red): the deploy finished, but the check
  afterwards failed. Open Zero Trust and check the application at once. To take
  the preview offline, remove its route: Cloudflare dashboard > **Workers &
  Pages** > `sidequest-preview` > **Settings** > **Domains & Routes**.

Open `https://<preview-host>/` in a browser, sign in with your email, and the app
loads with staging data.

## What the preview talks to

The preview Worker serves the web app and passes `/v1/*` to the **staging** API
only (`sidequest-api-staging`). It has no link to production. The app is built to
call the API on the preview's own address. No Supabase settings or keys are used,
so sign-in is not shown in the preview.

## Stop the preview

Remove the route as above, or delete the Access application and the DNS record.
The next run will then say blocked and publish nothing.
