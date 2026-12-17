# Sidequest privacy policy

**Effective date:** 2026-12-17
**Last updated:** 2026-12-17

This is the source of truth for privacy. Anything the app or the website says about privacy must match this page. When data collection changes, change this page in the same pull request. It must also update `docs/APP_STORE_PRIVACY.md`.

Status: **draft for the owner to complete and approve.** The lines marked **OWNER** below need the owner's own details. Do not publish this page until they are filled in.

## Who is responsible

Sidequest is run by an individual. Under UK GDPR that person is the "controller", the one who decides why and how your data is used.

- **Controller and contact: OWNER, fill in before publishing.** Name (or trading name), and an email address for privacy requests.

## The short version

- Sidequest finds activities near you. To do that it sends the area you are in, rounded to about 100 metres, to our server. Our server asks activity providers for results.
- You can use the app without an account. Without one, your saved spots and settings stay on your phone.
- If you sign in with your email, your saved spots and settings are also kept in our database so they follow you.
- We do not run adverts, analytics or tracking. We do not sell your data.
- You can delete your data from the Profile screen (see "How to delete your data").
- If you choose to email us feedback, you write it in your own mail app. The app sends nothing and adds no device or account details.

## What we collect, why, and on what basis

The "lawful basis" is the reason UK GDPR gives us for using the data. "Contract" means we need it to give you the service you asked for. "Legitimate interests" means a reasonable use that has a small effect on you and that we need to keep the service safe and working.

| Data | What it is | Why | Lawful basis | Who receives it | Where it is kept |
|---|---|---|---|---|---|
| Location for searches | Your phone's position (only if you allow location) or the city you picked. The app rounds it to 3 decimal places (about 110 m) before sending. Without permission or a picked city, the app uses central London | To find activities near you and sort them by distance | Consent for the phone's location (you can say no, and the OS permission can be withdrawn at any time). Contract for a city you pick | Our server (Cloudflare), then the providers listed below | Not stored by us beyond the short cache described below. Your phone keeps the picked city |
| Place name lookup | The same rounded position, sent to turn it into a town or area name for the screen | To show "near ..." wording | Same as above | Our server, then Geoapify | Not stored |
| Search words | Text you type in search | To filter results | Contract | Our server. Ticketmaster and Skiddle also receive the text. Viator and Geoapify results are filtered by it on our server | Part of a cache key for up to 6 hours |
| Filters | Time window, mood, budget, distance | To filter results | Contract | Our server, then the providers (not every provider takes every filter) | Same cache |
| Email address | The address you type to sign in | To send you a sign-in code and recognise your account | Contract | Supabase (sign-in service) and its email sender | Supabase, until you delete your account |
| Account id | A random id Supabase gives your account. Your sign-in token is checked by our server on each account request | To keep one person's data apart from another's | Contract | Supabase. Our server sees it only to apply rate limits and does not log it | Supabase |
| Saved spots | The activities you saved, a copy of their details at the time, when you changed them, and removals | To show your saved list on every phone you sign in on | Contract | Our server passes it to Supabase | Phone, and Supabase when signed in |
| Preferences | Location on or off, favourite moods, default budget and distance, and when you changed them | The same | Contract | Our server passes it to Supabase | Phone, and Supabase when signed in |
| Request records | One line per request to our server: method, a fixed route name, status, how long it took, whether it was rate limited, and whether each provider answered. No address, query, token, account id or position | To find faults and keep the service running | Legitimate interests | Cloudflare | Cloudflare's log retention, see below |
| Rate limiting | Cloudflare counts requests per network address (and per account id when signed in) to stop abuse. The count is not stored by us | To keep the service available to everyone | Legitimate interests | Cloudflare | Short-lived counter |
| Opening a booking site | When you tap a booking button, your browser opens the host's own site | To let you book | Contract | The host's site, under its own privacy policy. We send nothing about you | Not applicable |
| Feedback email | If you choose Feedback in Profile, your own mail app opens a draft to us. What you write and send is your email: your address and your message. The app sends nothing itself and adds no device, location or account details to the draft | To read your feedback, answer you and improve the app | Consent (you choose to write to us) | Us, through your mail provider and ours | Our mailbox, until you ask us to delete it or we no longer need it |
| Map pictures | The map asks OpenFreeMap for map tiles for the area you view. Your network address and the tile areas are visible to it | To draw the map | Contract | OpenFreeMap | Not by us. See their policy |

We do not send your email, account id or saved spots to the activity providers.

## What stays on your phone only

These are kept on the device and are removed when you uninstall the app or use "Delete my data":

- Saved spots and the list of changes waiting to be sent (`saved.activities`, `saved.changes`).
- Recently viewed activities, the last 10 (`recent.activities`).
- Default moods, budget and distance (`profile.vibeDefaults`).
- The location setting and the city you picked (`profile.locationServices`, `location.selectedCity`).
- A flag that says changes are waiting to sync (`profile.sync.pending`).
- A copy of recent activity results so the app opens fast and works offline.
- If you sign in, the sign-in session kept by the Supabase library.

## Who receives search data

Every search goes to our server first. Our server then asks the providers below. They see our server's address, not yours.

| Provider | What it receives | Used for |
|---|---|---|
| Geoapify | The rounded position and search radius and the mood categories. The rounded position again for name lookups. Place ids for place details | Places and place names |
| Viator | The nearest destination to your position (chosen on our server, so Viator gets a destination, not your position), dates, mood tags and your top price | Experiences |
| Ticketmaster | Your rounded position written as a short location code, the radius, dates, mood types and search text | Events |
| Skiddle | The rounded position, radius, dates and search text | UK events |

Provider keys are kept on our server and are never in the app.

## Feedback by email

The Profile screen has a Feedback row. It is shown only when the app build has a feedback address.

- Tapping it opens a draft email in your own mail app. The draft has a fixed subject and a few questions for you to answer.
- The app sends nothing itself. It adds no device, location or account details. You can edit or delete anything in the draft, or close it without sending.
- If you send it, we see your email address and your message. We keep them only to answer you and to improve the app, and we delete them if you ask.
- Your mail app and mail provider handle the email under their own terms.

## Where data is held and who processes it

These companies process data for us ("processors"):

- **Cloudflare**: runs our server, its short cache and its rate limits, and keeps request records. Cloudflare may process data outside the UK. **OWNER: confirm region and add the transfer safeguard Cloudflare lists in its data processing terms.**
- **Supabase**: sign-in and the database for saved spots and preferences. **OWNER: state the region of the Supabase project here.**

Geoapify, Viator, Ticketmaster and Skiddle receive search data as described above and handle it under their own policies. OpenFreeMap serves map tiles. Host booking sites are separate from us.

## How long we keep it

- **Account data** (email, account id, saved spots, preferences): until you delete your account.
- **Device data**: until you uninstall the app or use "Delete my data".
- **Server cache**: search results are cached by area (about 5 km cells), dates, filters and search words, not by person. They expire after 1 hour (Ticketmaster, Skiddle) or 6 hours (Viator, Geoapify) and are kept a short extra time to cover provider outages. Detail pages are cached the same way.
- **Feedback emails**: kept in our mailbox only to answer you and improve the app, and deleted when you ask.
- **Request records**: kept by Cloudflare under its log retention for our plan. **OWNER: confirm the number of days in the Cloudflare dashboard and write it here.**
- **Rate limit counters**: seconds to minutes.

## Your rights

Under UK GDPR you can ask us to:

- tell you what we hold and give you a copy;
- correct it;
- delete it;
- limit or object to how we use it;
- move it to another service (portability);
- stop at any time anything we do on the basis of your consent.

You can use your phone's settings to turn off location at any time. To use a right, write to the contact above. We aim to answer within one month. We do not make decisions about you by computer that have legal or similar effects.

## How to delete your data

- **Profile, "Delete my data".** When you are signed in, the app asks our server to delete your account. The server removes your saved spots, your preferences and your sign-in identity from Supabase. Only when the server confirms, the app clears everything it keeps on the phone and signs you out. If the server cannot do it, the app tells you and deletes nothing, so you can try again.
- **Signed out.** The same action clears only what is on your phone.
- **Uninstall.** Removes everything on the phone. It does not delete an account. Delete the account first if you want it gone.
- **By email.** You can always write to the contact above.

## Complaints

Tell us first and we will try to put it right. You can also complain to the Information Commissioner's Office (ICO), the UK data protection regulator:

- Website: https://ico.org.uk/make-a-complaint/
- Telephone: 0303 123 1113
- Post: Information Commissioner's Office, Wycliffe House, Water Lane, Wilmslow, Cheshire, SK9 5AF

## ICO data protection fee

UK controllers who process personal data must usually pay the ICO fee, unless an exemption applies. This depends on how Sidequest is run and the ICO's self-assessment at https://ico.org.uk/for-organisations/data-protection-fee/. **OWNER decision, left open:** run the ICO self-assessment and record here whether you are paying the fee or exempt, with the registration number if you pay. Until then this policy makes no claim either way.

## Not built yet

These features do not exist today. The app does not collect any data for them. We will update this policy before either one ships.

- **Push alerts** (weekend alerts). Proposal: [`docs/proposals/WEEKEND_ALERTS_PUSH.md`](proposals/WEEKEND_ALERTS_PUSH.md). It would need a device token and your alert settings.
- **Crash reporting.** Proposal: [`docs/proposals/CRASH_REPORTING.md`](proposals/CRASH_REPORTING.md). It would send crash details from your phone to a reporting service.

## Changes to this policy

When this page changes, the "Last updated" date changes. Material changes will also be shown in the app.

## Where each statement comes from in the code

For reviewers:

- Rounding to 3 decimals, default city London, search parameters: `lib/features/activities/data/api_activity_repository.dart`, `lib/features/location/location_service.dart`.
- What each provider receives: `backend/src/providers/geoapify.ts`, `viator.ts`, `ticketmaster.ts` (`geohash.ts`), `skiddle.ts`.
- Cache keys and lifetimes: `backend/src/activities.ts` (`keyFor`, `ACTIVITY_CONFIG`).
- Request records: `backend/src/log.ts` and `[observability]` in `backend/wrangler.toml`. Rate limits: `backend/src/ratelimit.ts`, `backend/src/index.ts`.
- Sign-in by email code: `lib/core/auth/supabase_auth_service.dart`.
- Synced data: `lib/core/api/sync_client.dart`, `backend/src/sync.ts`, `supabase/migrations/` (`saved_spots`, `user_preferences`), `lib/features/profile/application/synced_preferences.dart`.
- Data kept on the phone: the storage keys listed above, in `lib/features/discovery/application/`, `lib/features/profile/application/` and `lib/features/location/`.
- Map tiles: `mapStyleUrl` in `lib/features/map/presentation/map_surface.dart`.
- Feedback email: `AppConfig.feedbackUri` in `lib/core/config/app_config.dart` builds a `mailto:` address only from the `FEEDBACK_EMAIL` build setting. The subject and prompts are in `lib/core/wording/feedback_wording.dart` and hold no device or account details. `lib/features/profile/presentation/feedback_row.dart` opens it through `HostSiteLauncher`, so the app sends nothing itself.
- Booking links: `lib/features/discovery/presentation/host_site_launcher.dart`.
