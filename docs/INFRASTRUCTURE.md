# Sidequest infrastructure

**Checked against the repository on 2026-12-09.** This guide describes the intended shape and what the checked-in code can demonstrate. A workflow, binding, key name, or open setup issue does not prove that an account resource exists or that a deployment succeeded. Where there is no evidence, the status below says **not yet verified**.

## The short version

Sidequest is an iPhone app. It can show bundled sample activities without an internet connection. In API mode, it asks a Cloudflare Worker for nearby activities. The Worker asks activity providers and can cache results in Cloudflare KV, a small fast store. Supabase holds email sign-in and, for signed-in people, saved spots and preferences. The code is built; it stays off until the owner sets it up ([setup/SUPABASE.md](setup/SUPABASE.md)). Signed out, or with sync off, data is stored only on the phone and is lost on uninstall.

The approved split is Cloudflare Workers + KV for activity search and cache, and Supabase Auth + Postgres for identity and personal data. This decision is recorded in [#83](https://github.com/Lucaas27/sidequest-app/issues/83), [#106](https://github.com/Lucaas27/sidequest-app/issues/106), [#168](https://github.com/Lucaas27/sidequest-app/issues/168). The design and provider tracker is [#68](https://github.com/Lucaas27/sidequest-app/issues/68).

## How the pieces connect

```mermaid
flowchart LR
  subgraph Runtime[When someone uses the iPhone app]
    Phone[Flutter app on iPhone\nSample data and local storage]
    Worker[Cloudflare Worker\nActivity API]
    KV[Cloudflare KV\nActivity cache]
    Viator[Viator]
    TM[Ticketmaster]
    Skiddle[Skiddle]
    Geo[Geoapify]
    SupaAuth[Supabase Auth\nGuest identity - planned]
    PG[Supabase Postgres\nSaved spots and preferences - planned]
    Maps[MapLibre map\nOpenFreeMap tiles, no key]
    Booking[Provider booking page]
    Phone -->|Public app config: source and API base URL| Worker
    Worker <--> |Read and write cached search data| KV
    Worker -->|Private server credentials stay here| Viator
    Worker --> TM
    Worker --> Skiddle
    Worker --> Geo
    Phone -.->|Future sign-in and personal data requests| SupaAuth
    SupaAuth -.->|Future protected user data| PG
    Phone -->|Map tiles and credit line| Maps
    Phone -->|Open external link| Booking
  end
  subgraph Delivery[Development and delivery - separate from app runtime]
    Mac[Owner's Mac\nFlutter and Xcode]
    GH[GitHub\nCode and pull requests]
    CI[GitHub Actions\nChecks]
    Factory[Software factory\nIssue work and reviews]
    MCP[MCP connections\nScoped tools, when configured]
    CF[Cloudflare account\nWorker environments]
    SB[Supabase projects\nNot verified configured]
    Mac -->|Build and install over cable or paired Wi-Fi| Phone
    Factory -->|Change code on a branch| GH
    GH -->|Pull request triggers checks| CI
    CI -->|After merge: staging deploy; manual workflow: production| CF
    Factory -.->|Authorized setup or inspection only| MCP
    MCP -.-> CF
    MCP -.-> SB
  end
```

Solid arrows are existing or intended user-facing flows; dotted arrows are future or conditional access. The phone's `ACTIVITY_SOURCE`, and `API_BASE_URL` are **public app configuration**: anything shipped in an app can be inspected, so none is a server secret. Provider API keys and Cloudflare deploy credentials belong in Worker secrets or GitHub's protected secret store, never in the app, source files, or logs. Supabase's publishable key may be in the app only alongside strict database access policies; privileged service-role keys must stay server-side. No actual key or URL is included here.

The runtime path (top) is separate from the delivery path (bottom). A factory MCP connection is a tool used during development, not something the installed app uses. MCP access depends on owner sign-in, project scoping and permissions; it is not evidence of production access.

## Everyday flows

1. **Open the app and find nearby activities.** A development build defaults to bundled sample data. In API mode, the app sends the configured base URL and search filters to the Worker. The Worker combines configured providers, normalises and ranks results, and uses KV for cached results where available. The current Worker implements activity search and detail code, but setup and live provider responses still need verification. The map shows real streets from OpenFreeMap through MapLibre on iPhone, Android and the web, with no key.
2. **Save a spot and use it offline.** Today, saving writes an activity snapshot to phone storage; it remains available offline on that installation. When the person is signed in and sync is set up, the app also sends the save to their account through the `/v1/me/saved` Worker routes, so it comes back on a new phone after sign-in. Signed out, it stays on the phone only. Sync is built but not verified against a live project.
3. **Open a booking link.** When an activity supplies a booking or host link, the detail screen opens it outside Sidequest. The provider handles availability, checkout and payment; Sidequest does not process the booking.
4. **A provider or internet connection fails.** The Worker has time limits, per-provider error handling, cache fallback and retry hints in its code. If there is no usable cached result and no network, API mode can fail; it does not silently substitute sample data. Sample mode works without network. A failed external booking page is outside Sidequest's control.
5. **Update backend and install a new iPhone build.** A change is reviewed in a GitHub pull request and checked by Actions. After merge to `main`, backend changes can trigger staging deployment if deployment credentials/resources are configured. Production is a separate manual workflow. CI also runs an unsigned iOS build to catch build breaks. To sign and install a phone build, the owner runs the documented Mac script with Xcode and a chosen config; CI does not install it. Free Apple personal-team signing expires after 7 days, so reinstall is needed ([Apple account guide](https://developer.apple.com/help/account/basics/about-your-developer-account/)). See [Release builds](RELEASE.md).

## Environments and delivery

| Environment | App and data | How changes get there | Evidence in this checkout |
|---|---|---|---|
| Development | `config/dev.json` selects sample data. Local Worker bindings are empty Wrangler simulations. Phone preferences/saves are local. | Developer runs Flutter and `wrangler dev`; no cloud account is needed for these local checks. | Implemented local code; actual Mac/device use is owner-verified. |
| Staging | Intended Worker/KV resources are separate from production. The app can be built with ignored `config/staging.json`. Supabase development project/configuration is not verified. | A staging workflow exists for backend changes merged to `main`; account-resource validation/ID support is proposed in unmerged [#177](https://github.com/Lucaas27/sidequest-app/pull/177). App config guide: [#165](https://github.com/Lucaas27/sidequest-app/issues/165). | Workflow/config exists; resource readiness and a live successful deploy are **not verified here**. |
| Production | Intended separate Worker/KV resources and ignored `config/production.json`. Production Supabase project and provider credentials are not verified. | A manual production workflow exists for `main`; it depends on account resources and deploy secrets. CI only makes an unsigned iOS build; signing and installing a new iPhone build stay manual on the owner's Mac. | Workflow/config exists; resource readiness, production deployment and account data are **not verified here**. |

The D1 binding was removed from the Wrangler file in #164; D1 is not the approved user-data destination and nothing used it. Deploy setup is in the [backend README](../backend/README.md#deploy).

## Services at a glance

Status meanings: **implemented in code** means repository code exists; **configured** means a repository/workflow declares a setting, not that an account is ready; **live verified** requires successful evidence from the real service; **not yet verified** means evidence is missing; **planned** means the approved behaviour is not implemented.

| Service | Purpose and environment | Status | Costs, limits and how to verify |
|---|---|---|---|
| Flutter / iPhone local storage | App screens, sample activities, saved snapshots and preferences on device. | Implemented in code. First real phone install remains unverified (#111). | Free personal-team profiles expire after 7 days; Apple also applies free-team app/device limits whose exact account state is unknown. Check Xcode signing and reinstall on the owner's iPhone. |
| Cloudflare Worker | Activity API and provider coordination; local, staging and production targets declared. | Implemented in code; deploy workflow exists, but readiness work in [#177](https://github.com/Lucaas27/sidequest-app/pull/177) is unmerged; live status not yet verified. | Cloudflare plan and request usage determine cost/limits. Check the [official Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/) and actual account usage. Confirm a deployment in Actions and call its health check. |
| Cloudflare KV | Cache and scheduled provider reference refresh. Cron is declared for daily 03:00 UTC; scheduled handler refreshes Viator destinations. | Code/configured; live namespace and successful scheduled run not yet verified. | KV has plan-specific operation/storage limits. Check [official KV limits and pricing](https://developers.cloudflare.com/kv/platform/limits/) and account usage. Verify namespace binding and scheduled invocation in Cloudflare. |
| Supabase Auth + Postgres | Email sign-in and saved spots/preferences with row access policies (`supabase/migrations`). No guest identity. | Code built (#96, #97, #167). Project, tables and Worker variables are owner setup and not verified here. | Do not infer a project or price. Check the [Supabase pricing page](https://supabase.com/pricing) and project usage before setup. Setup remains owner-gated in [#170](https://github.com/Lucaas27/sidequest-app/issues/170) (guide: [setup/SUPABASE.md](setup/SUPABASE.md)); migrations/access work is tracked by [#97](https://github.com/Lucaas27/sidequest-app/issues/97). |
| Viator, Ticketmaster, Skiddle | Experiences and event listings through Worker adapters. | Adapter code implemented; provider keys/accounts, live data and current terms not verified. | Quotas/approval/commercial terms are provider-specific and may change. Check official [Viator partner](https://www.viator.com/partner), [Ticketmaster developer](https://developer.ticketmaster.com/products-and-docs/apis/getting-started/), and [Skiddle API](https://www.skiddle.com/api/) materials and each account dashboard. Setup guide: [#171](https://github.com/Lucaas27/sidequest-app/issues/171). |
| Geoapify | Place search and reverse lookup for a coordinate. | Adapter code implemented; key/account and live response not verified. | Check [Geoapify pricing](https://www.geoapify.com/pricing/) and account quota. Configure/test only through the provider setup steps in #171. |
| Private web preview (`sidequest-preview` Worker) | The web app built from each push to `main`, at `sidequest-preview.lucasgomes.dev` only, behind Cloudflare Access (owner's email only). It passes `/v1/*` to the staging API and never to production. No Supabase settings, so accounts are hidden. | Live. Web preview run 49528035190 (merge `fe7d9ad`, 2026-12-15) deployed it and passed the Access checks on `/`, `/v1/health` and `/v1/activities`. The owner has opened it on an iPhone. | Uses the existing Cloudflare deploy secrets; no new secret. `workers.dev` and preview URLs are off. Guide: [setup/WEB_PREVIEW.md](setup/WEB_PREVIEW.md). |
| OpenFreeMap | Map tiles in the app, drawn by MapLibre (`maplibre_gl`). | Built. Checked in a browser; iPhone and Android rendering not yet checked on a device. | Free, no account or key. The credit line "OpenFreeMap © OpenMapTiles Data from OpenStreetMap" must stay visible on the map. |
| GitHub Actions | Flutter/backend checks, factory tests, secret scanning, an unsigned iOS build (no signing, no keys) and backend deployment workflow. | Workflow implemented; successful checks are evidenced per run. Account secrets and deploy success are not assumed. | GitHub plan limits can apply; inspect repository Actions and billing/settings. A green check alone does not prove a deploy occurred: the deploy job may be skipped when secrets are missing. |
| Software factory and MCP | Factory works issues/branches/PRs; optional Cloudflare/Supabase MCP access supports scoped account inspection/setup. | Factory integration exists; external MCP connections and account permissions are not verified. | No service/account provisioning is implied. Owner connects and checks scoped read-only access using [#169](https://github.com/Lucaas27/sidequest-app/issues/169). |
| Mac, Flutter and Xcode | Sign and manually install the iPhone app (CI builds it unsigned). | Build/install recipe implemented; first install unverified. | Requires the owner's Mac, Xcode, Apple ID and connected/paired phone. Free profile expiry is 7 days; see [Apple's guide](https://developer.apple.com/help/account/basics/about-your-developer-account/) and [release steps](RELEASE.md). |
| Push and crash reporting | Future notifications and crash visibility. | Push is deferred ([#98](https://github.com/Lucaas27/sidequest-app/issues/98)); the Proposed plan is APNs straight from the Worker with no Firebase, needs a paid Apple team and an APNs key, and is in [WEEKEND_ALERTS_PUSH.md](proposals/WEEKEND_ALERTS_PUSH.md); crash reporting is a Proposed recommendation, waiting for the owner, in [`proposals/CRASH_REPORTING.md`](proposals/CRASH_REPORTING.md) ([#113](https://github.com/Lucaas27/sidequest-app/issues/113)); no SDK is added. | No push or crash-reporting service should be described as live. |

**Pricing checked 2026-12-09.** The linked official pricing pages are the source of current rates; this guide records no estimated bill because account plans, usage and negotiated/provider terms are not available here. Recheck before enabling or increasing usage. Setup tracking: Cloudflare readiness [#164](https://github.com/Lucaas27/sidequest-app/issues/164), app environment config [#165](https://github.com/Lucaas27/sidequest-app/issues/165), MCP [#169](https://github.com/Lucaas27/sidequest-app/issues/169), Supabase project [#170](https://github.com/Lucaas27/sidequest-app/issues/170), providers [#171](https://github.com/Lucaas27/sidequest-app/issues/171), and Maps [#172](https://github.com/Lucaas27/sidequest-app/issues/172). These guides/issues explain owner account actions; the factory can edit code and run local checks, but cannot infer live resources or perform owner-only setup.

## Security and ownership

- Keep app configuration limited to non-privileged values. API base addresses are visible in a shipped app. The map needs no key: it is MapLibre with free OpenFreeMap tiles, and the OpenFreeMap and OpenStreetMap credit line must stay visible on it.
- Keep provider keys in Cloudflare Worker secrets, and Cloudflare deployment credentials in GitHub Actions secrets. The app never receives provider keys. Never commit or paste secret values.
- Supabase's client-facing publishable key is not a substitute for access control. Once implemented, every user's rows must be protected by database row policies; privileged service keys stay on a trusted server. Apply migrations to development first and verify policies before any production change.
- Owner actions include signing into provider/cloud accounts, approving any project/cost, configuring restricted credentials, verifying live deployments and installing on the physical phone. The factory can document, change repository code, run local tests, and use explicitly authorized scoped tools. Account setup issues remain the checklist; this guide does not repeat their steps.
