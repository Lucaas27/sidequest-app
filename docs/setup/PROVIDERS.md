# Activity provider accounts and Worker secrets

Status: guide for the owner (issue #171). Follow it by hand. Nothing here needs a code change.

The Worker (`backend/`) gets activities from four providers. Each one needs an
account and a key. The key is stored as a **Worker secret** on the staging
environment. A provider with no key is skipped, so you can add them one at a time.

| Provider | What it gives the app | Secret name (exact) | Used by |
|---|---|---|---|
| Viator | Experiences and tours | `VIATOR_API_KEY` | `GET /v1/activities`, `GET /v1/activities/{id}` |
| Ticketmaster | Events | `TICKETMASTER_API_KEY` | `GET /v1/activities` |
| Skiddle | UK events | `SKIDDLE_API_KEY` | `GET /v1/activities` |
| Geoapify | Places, and the neighbourhood name for a spot | `GEOAPIFY_API_KEY` | `GET /v1/activities`, `GET /v1/places/reverse` |

These names are the ones the Worker reads (`backend/src/index.ts`). A different
spelling is silently ignored, so copy them exactly.

## Rules for every step

- Use placeholders in notes and chat: `<your key>`, `<subdomain>`. Never paste a real key into Git, an issue, a PR, a screenshot or a chat.
- Paste a key only into the `wrangler secret put` prompt. It hides what you type.
- Do not put a key in `wrangler.toml`, a `--dart-define` or a workflow file.
- Limits and prices change. For each provider, read the limits on the provider's own page (linked below) on the day you sign up. This guide does not copy numbers that can go out of date.
- Use staging first. Production gets its own keys later (see "Production" at the end).

## Before you start

You need the Cloudflare login from the [backend deploy steps](../../backend/README.md#deploy).
From the `backend/` folder:

```bash
npx wrangler whoami
```

It prints your account email and account name. Do not share that output.

## 1. Viator (experiences)

Viator's Partner API is for approved partners. Access is by application, and
approval can take days.

1. Go to the Viator partner programme page: <https://www.viator.com/partners/>. Choose the affiliate or API partner option and apply with your site or app details.
2. When approved, sign in to the partner dashboard and open the API area (the developer or "Partner API" section).
3. Copy the **API key** for the **production** environment if you have one, or the sandbox key if that is all you have been given. Note which one it is. (The Worker sends it in the `exp-api-key` header.)
4. Check on Viator's own page: the request limits, which endpoints your access level includes, and the rules for showing Viator content and links. Docs: <https://docs.viator.com/partner-api/technical/>.

Store it as a staging secret (the command asks you to paste the key):

```bash
npx wrangler secret put VIATOR_API_KEY --env staging
```

Check it works (prints the Viator source status and a count, never the key):

```bash
curl -s "https://sidequest-api-staging.<subdomain>.workers.dev/v1/activities?lat=51.5074&lng=-0.1278" \
  | jq '{viator: .sources.viator, items: (.items | length)}'
```

`"viator": "ok"` (or `"cached"`) means the key works. `"off"` means the secret
is missing or misspelt. `"degraded"` means the key was sent but Viator refused
it or failed, so check the key and your access level. The Worker also reads
this key on its schedule to refresh Viator destinations.

## 2. Ticketmaster (events)

1. Go to <https://developer.ticketmaster.com/> and choose **Get your API key** (create a free account first if asked).
2. Verify your email, sign in, and open **My Apps**. Create an app if none exists.
3. Copy the **Consumer Key**. That is the value for `TICKETMASTER_API_KEY`. Do not copy the Consumer Secret; the Worker does not use it.
4. Check on Ticketmaster's page, the Discovery API getting-started page (<https://developer.ticketmaster.com/products-and-docs/apis/getting-started/>): the daily request quota, the per-second rate limit, and the terms for showing events and linking to tickets.

```bash
npx wrangler secret put TICKETMASTER_API_KEY --env staging
```

Check it works:

```bash
curl -s "https://sidequest-api-staging.<subdomain>.workers.dev/v1/activities?lat=51.5074&lng=-0.1278" \
  | jq '{ticketmaster: .sources.ticketmaster, items: (.items | length)}'
```

## 3. Skiddle (UK events)

1. Go to <https://www.skiddle.com/api/> and read the API page. Create a Skiddle account if you do not have one.
2. Request API access from that page (it asks what you are building). Wait for the approval email if there is one.
3. Copy the **API key** from your Skiddle account's API area. The Worker sends it as the `api_key` query parameter.
4. Check on Skiddle's page: the request limits, whether commercial use is allowed, and the credit and link rules.

```bash
npx wrangler secret put SKIDDLE_API_KEY --env staging
```

Check it works:

```bash
curl -s "https://sidequest-api-staging.<subdomain>.workers.dev/v1/activities?lat=51.5074&lng=-0.1278" \
  | jq '{skiddle: .sources.skiddle, items: (.items | length)}'
```

Skiddle only covers the UK, so use a UK point such as the London one above.

## 4. Geoapify (places and neighbourhood names)

1. Go to <https://www.geoapify.com/> and choose **Sign up** for the free plan.
2. Open your projects page (<https://myprojects.geoapify.com/>) and create a project, for example "Sidequest staging".
3. Copy the project's **API key**. It is the value for `GEOAPIFY_API_KEY`.
4. Check on Geoapify's pricing page (<https://www.geoapify.com/pricing/>): the free daily credits, the request rate, and whether the free plan allows your use. Their terms ask for an OpenStreetMap and Geoapify credit. The API already returns the credit text in `attribution`, and the app must show it.
5. Optional: in the project settings, limit the key to what you need and watch its usage there.

```bash
npx wrangler secret put GEOAPIFY_API_KEY --env staging
```

Geoapify powers two routes. Check the reverse-place route (prints only the HTTP status):

```bash
curl -s -o /dev/null -w "%{http_code}\n" \
  "https://sidequest-api-staging.<subdomain>.workers.dev/v1/places/reverse?lat=51.5074&lng=-0.1278"
```

- `200` means the key works.
- `500` means the secret is not set (the Worker says "The places provider is not configured").
- `502` means the key is set but Geoapify refused or failed. Check the key and your quota.

And the places source in the activity search:

```bash
curl -s "https://sidequest-api-staging.<subdomain>.workers.dev/v1/activities?lat=51.5074&lng=-0.1278" \
  | jq '{geoapify: .sources.geoapify, items: (.items | length)}'
```

## Confirm the names (no values shown)

After storing all four, list what the staging Worker has:

```bash
npx wrangler secret list --env staging
```

It prints secret **names** only, never values. You should see
`GEOAPIFY_API_KEY`, `SKIDDLE_API_KEY`, `TICKETMASTER_API_KEY` and
`VIATOR_API_KEY` (plus any other secrets, such as Supabase ones, if added). A
name that is missing or spelt differently means the provider shows `"off"`.

To check all four sources in one go:

```bash
curl -s "https://sidequest-api-staging.<subdomain>.workers.dev/v1/activities?lat=51.5074&lng=-0.1278" \
  | jq '{sources: .sources, items: (.items | length)}'
```

## If a check fails

| What you see | Likely cause | What to do |
|---|---|---|
| `"off"` for a provider | Secret missing or the name is spelt differently | Run `npx wrangler secret list --env staging`, then `secret put` the exact name |
| `"degraded"` | Wrong or unapproved key, quota used up, or the provider is down | Check the key on the provider's page and the usage there. Try again later |
| `items` is `0` but the status is `ok` | No matching activities near that point or time | Try another UK point or no filters. It does not mean the key is wrong |
| `jq: command not found` | `jq` not installed | `brew install jq`, or drop the `| jq ...` part and read the JSON by eye (it holds no key) |
| HTTP `426` | App build gate | Send a current build header, `-H "X-App-Build: <current build number>"` |

## Production

Production is a separate Worker with its own secrets. Repeat each
`secret put` with `--env production`, using separate keys if the provider allows.
Do that only when you are ready to launch.

## Rotating or removing a key

See [docs/SECRETS.md](../SECRETS.md). In short: make a new key at the provider,
run `secret put` for the same name (it replaces the old value), check again with
the commands above, then delete the old key at the provider. To turn a provider
off, run `npx wrangler secret delete <NAME> --env staging`.

## After this guide

Record in the PR or issue which providers you signed up for and which checks
passed. Never record the keys.
