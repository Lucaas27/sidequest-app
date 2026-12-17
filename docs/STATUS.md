# Project status

Written 2026-12-17. Update this page in the same pull request that changes any status below.

GitHub CLI was not signed in when this page was written, so the issue states below are **unverified**. The issue numbers come from the phase order recorded on 2026-12-12.

## Built

- Discover feed with search and filters (time, budget, mood).
- Mood Quiz (its own tab and the Explore quiz card share the same filters).
- Saved activities, kept on the phone.
- Profile with the preferences that work.
- Map search of the visible area on a real street map (MapLibre with free OpenFreeMap tiles, no key; the OpenFreeMap credit line stays on the map). Tests use an offline fallback map.
- Activity detail that opens the host's own site.
- Cloudflare Worker activity API with Geoapify, Skiddle, Ticketmaster and Viator providers, and a KV cache.
- Sample data fallback when no API is set.
- Email account sign-in with a 6-digit code (#96): built. Profile has a sign-in sheet, the Worker checks the sign-in on `/v1/me`, and each staging deploy runs an automatic account check. The owner has not yet checked real sign-in on a phone (see the manual check in [setup/SUPABASE.md](setup/SUPABASE.md)).
- Sync of saved spots and preferences (#97, #167): built. Signed-in people's saved spots and preferences go to their account through the Worker and come back after sign-in on any device. Removals are kept so an old copy cannot bring a spot back. Not yet turned on: owner steps are in the [owner checklist](setup/OWNER_LAUNCH.md). Not checked against a real Supabase project or a phone. Signed-out data stays on the phone only and is lost on uninstall.
- "Delete my data" in Profile: built. Signed in, it asks the Worker to delete the account (`DELETE /v1/me`), and only when the Worker confirms does the app clear the phone and sign out. With an older Worker, or before the owner has run the database step (see the [owner checklist](setup/OWNER_LAUNCH.md)), nothing is removed and the app says so. Signed out, it clears the phone only. Not checked against a real account or a phone.
- Privacy and deletion (#110): built. The policy, its public page, the Profile privacy link and the App Store answers with the code behind each are written ([PRIVACY.md](PRIVACY.md), [APP_STORE_PRIVACY.md](APP_STORE_PRIVACY.md)). Owner steps are in the [owner checklist](setup/OWNER_LAUNCH.md). Not checked on a phone or against a real account.
- API protection (#99): done. Public routes are limited per address, and `/v1/me` per address and per signed-in account (30 a minute). No device attestation; see "API protection" in [backend/README.md](../backend/README.md).
- Monitoring (#100): done. A check every 15 minutes posts to a private webhook when a provider has failed for 30 minutes or used over 80% of its daily allowance, at most once an hour per problem. See "Alerts" in [backend/README.md](../backend/README.md).
- Feedback row in Profile: built. It opens the person's own mail app, addressed to `FEEDBACK_EMAIL`, and is hidden until the owner sets that address (step 9 of the [owner checklist](setup/OWNER_LAUNCH.md)). Not checked on a phone.
- Tester guide: written ([TESTER_GUIDE.md](TESTER_GUIDE.md)). Its rough-edges list must match this page. Not checked on a phone.
- CI: Flutter checks, factory tests, backend checks, secret scan and an unsigned iOS build.
- Private web preview on every push to `main`: built and live at `sidequest-preview.lucasgomes.dev`, behind Cloudflare Access, using the staging API only. Verified: Web preview run 49528035190 (push of merge `fe7d9ad44f72d3c631ea46c381038739126b943c`, 2026-12-15) succeeded, with the deploy and the Access checks on `/`, `/v1/health` and `/v1/activities` passing before and after the deploy. The owner has opened it on an iPhone. Guide: [setup/WEB_PREVIEW.md](setup/WEB_PREVIEW.md).

Signing the app and installing it on the phone stay manual, on the owner's Mac (see [Release builds](RELEASE.md)).

## Pending, in phase order

**Owner steps.** [setup/OWNER_LAUNCH.md](setup/OWNER_LAUNCH.md) is the single list of what only the owner can do. Check it before the rows below.

| Phase | Work | Issue |
|---|---|---|
| 1. Setup guides and decisions | Supabase project setup guide: guide written ([setup/SUPABASE.md](setup/SUPABASE.md)). Owner steps left: see the [checklist](setup/OWNER_LAUNCH.md). Not checked against a real project | #170 |
| | Provider accounts and keys guide (written: [setup/PROVIDERS.md](setup/PROVIDERS.md)). Owner steps left: see the [checklist](setup/OWNER_LAUNCH.md). Not checked with real keys | #171 |
| | Crash reporting: recommendation written ([proposal](proposals/CRASH_REPORTING.md)), waiting for the owner; no SDK added | #113 |
| | Weekend alerts push plan written, Proposed ([proposals/WEEKEND_ALERTS_PUSH.md](proposals/WEEKEND_ALERTS_PUSH.md)); push is not built and needs a paid Apple team, so the alerts toggle stays hidden | #98 |
| 4. Sync | Built. Owner steps left: see the [checklist](setup/OWNER_LAUNCH.md). Not checked against a real Supabase project or a phone | #97, #167 |
| 5. Privacy and deletion | Built. Policy ([PRIVACY.md](PRIVACY.md)), public page, in-app "Delete my data" and App Store answers ([APP_STORE_PRIVACY.md](APP_STORE_PRIVACY.md)). Owner steps left: see the [checklist](setup/OWNER_LAUNCH.md). Not checked on a phone or against a real account | #110 |

In-app account deletion (#110) is built, so email sign-in can ship once the owner has run the deletion SQL and checked it on a phone.

All issue states above are unverified. Phases are planned one after another: do not start Supabase code before the setup guide exists.

## Live staging walk-through (2026-12-17)

Commit tested: `744889a`.

**Staging data: not reached, so nothing was seen on it.** The staging API sits behind Cloudflare Access (the preview address answers with a redirect to the sign-in page), and the docs do not give a full direct staging address. The `--api-url` option of the phone check was not run, and no address was guessed.

**What was walked instead.** Every screen of the phone check, at 375x667 and 390x844, in a release web build in headless Chromium. All passed with no page errors or blank pages. Data used:

| Screens | Data |
|---|---|
| Explore, Filters, Detail, Mood Quiz, Saved (with and without spots), Profile, Delete my data | Built-in sample data |
| Explore empty, Explore error, Explore slow, No results, Filters empty | Local test server answering empty, error and slow lists |
| Sign-in sheet, code step, wrong code, too many tries, bad email, waiting | Local test server with fake sign-in settings (`--accounts`); no real email or code |
| Map | Page and controls only. The map library and tiles do not load in this check, so no streets were seen |

No new layout problem was found, so nothing was changed in the app.

**Not checked yet:**

- Any screen on real staging data (needs a machine that can pass Access, or the staging address).
- Real iPhone Safari rendering, touch feel, safe areas and fonts.
- Real sign-in with an email and a code.
- Saved spot and preference sync, and "Delete my data" against a real account.
- The map with real streets.
- The steps in the [owner checklist](setup/OWNER_LAUNCH.md) that switch these on.

## First minute at phone size (2026-12-17)

Commit tested: `c615574`.

What a new person sees on first launch was walked in a release web build in headless Chromium, at 375x667 and 390x844 (16 pictures, all passed with no page errors or blank pages). Every picture was looked at. No layout problem needed a fix, so the app was not changed.

| Screen | Data |
|---|---|
| Welcome | Built-in sample data |
| Location explanation, city picker, feed after choosing a city ("In London", Change) | Built-in sample data |
| Explore | Built-in sample data |
| Saved with no spots | Built-in sample data |
| Explore with an error ("Nothing loaded yet", Retry) and with an empty list | Local test server answering an error and an empty list |

Staging data was not used or reached.

Small things seen, left as they are: the feed says "0 spots" above the empty-list message; the Saved tab shows a faint round shape just above the tab bar.

**Needs a real iPhone:**

- The system location permission prompt that follows "Use my location". This check never shows it.
- Safe areas (notch, home bar), real fonts and how the pages feel to touch, in iPhone Safari.
- Welcome and location pages on an actual first install (this check sets the browser's stored flags directly).
- Starting with no network on a real phone. The error page was shown by a test server, not by a phone with no signal.

## Offline and slow network at phone size (2026-12-17)

The phone check has three new screens, at 375x667 and 390x844 (6 pictures, all passed with no page errors or blank pages). Every picture was looked at and no layout problem needed a fix, so the app was not changed.

| Screen | What it shows |
|---|---|
| `explore-offline` | Results stored earlier, with the 'may be out of date' note, Try again and the stored count |
| `saved-offline` | A saved spot opened with no connection, with its 'Saved earlier' note and the booking button |
| `explore-nocache` | First visit with no connection: 'Nothing loaded yet' and Retry (same page as `explore-error`) |

Seen only in headless Chromium, with a test server that closes the connection. Data: built-in sample data.

**Needs a real iPhone:** a real loss of signal (airplane mode, a lift, a tunnel), how the app behaves when the network returns, and iPhone Safari's rendering, touch feel, safe areas and fonts.

Small thing seen, left as it is: on the saved spot page the note reads "Couldn't check for the latest details. Saved earlier. Details may be out of date." Two sentences say nearly the same thing.

## Left out on purpose

- #68: a tracker, not a piece of work.
- #112: a manual check on a real phone (owner).
- #116: needs a Mac with Xcode.
