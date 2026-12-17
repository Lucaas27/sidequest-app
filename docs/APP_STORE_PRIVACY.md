# App Store privacy answers

Answers for the "App Privacy" section of App Store Connect, and the code that
backs each one. The policy in [`PRIVACY.md`](PRIVACY.md) is the source of truth
for what is collected. If the two disagree, fix this page.

Last checked against the code: 2026-12-17. Change this page in the same pull
request as any change to what the app collects. Nothing here has been entered in
App Store Connect: the owner does that.

## Words Apple uses

- **Collected**: the data leaves the phone and we or a partner can read it for
  longer than it takes to answer the request.
- **Linked to the person**: the data is tied to their account or device.
- **Tracking**: joining their data with other companies' data for ads, or
  sharing it with data brokers. Sidequest does none of this, so every answer is
  **Not used for tracking**.

## Answers by data type

| Apple data type | Collected? | Linked to the person? | Tracking | Purpose to pick | What backs it up |
|---|---|---|---|---|---|
| Contact info: email address | Yes, only if they sign in | Yes | No | App functionality | `SupabaseAuthService.sendEmailCode` and `verifyEmailCode` in `lib/core/auth/supabase_auth_service.dart` send the email to Supabase for a sign-in code. Sign-in is shown only when both Supabase settings are in the build (`AppConfig.authAvailable`, `lib/core/config/app_config.dart`). Nothing else reads the email. |
| Identifiers: user id | Yes, only if they sign in | Yes | No | App functionality | Supabase gives the account a random id. The Worker reads it from the sign-in token only to apply the account rate limit and to let the database match rows to the person (`verifyBearer` in `backend/src/auth.ts`, the account limit in `backend/src/index.ts`). `backend/src/log.ts` never receives it. |
| Identifiers: device id (IDFA, IDFV) | No | Not applicable | No | Not applicable | No advertising, analytics or attribution package in `pubspec.yaml`. The app does not use `AppTrackingTransparency`, so no tracking prompt is needed. |
| Location: precise location | Yes, only if they allow location | No | No | App functionality | `GeolocatorLocationService.current` in `lib/features/location/location_service.dart` asks the phone for a position only after the person turns location on and allows it. `ApiActivityRepository` (`lib/features/activities/data/api_activity_repository.dart`) rounds it to 3 decimals (about 110 m) before sending to the Worker, which is finer than Apple's "coarse" (3 km), so we answer **precise**, the safer choice. The Worker caches by 5 km area, not by person (`keyFor` in `backend/src/activities.ts`) and its request records hold no position (`backend/src/log.ts`). Our servers do not keep it against an account: see the note below. |
| Location: coarse location | Yes, if they pick a city instead | No | No | App functionality | Picked city: `LocationController` (`lib/features/location/location_controller.dart`, key `location.selectedCity`) and the city list in `lib/core/market/launch_cities.dart`. Without permission or a city, the app uses central London. |
| User content: saved spots | Yes, only if signed in | Yes | No | App functionality | Signed out, spots stay on the phone (`SavedController`, key `saved.activities`). Signed in, `SavedSync` (`lib/features/discovery/application/saved_sync.dart`) and `SyncClient` (`lib/core/api/sync_client.dart`) send them to the Worker routes in `backend/src/sync.ts` (`applySavedChange`, `listSaved`), stored in `saved_spots` (`supabase/migrations/`). Row level security limits each row to its owner. |
| User content: other (preferences) | Yes, only if signed in | Yes | No | App functionality | Location on or off, favourite moods, default budget and distance. `PreferencesSync` (`lib/features/profile/application/preferences_sync.dart`), `SyncedPreferences`, `applyPreferences` in `backend/src/sync.ts`, table `user_preferences`. |
| Usage data: product interaction, advertising data | No | Not applicable | No | Not applicable | No analytics package in `pubspec.yaml`. Recently viewed activities (`RecentlyViewedController`, key `recent.activities`) stay on the phone and are never sent. |
| Usage data: search history | No | Not applicable | No | Not applicable | Search words go to the Worker to filter results and form part of a cache key, which is not tied to a person (`keyFor`, `backend/src/activities.ts`). They are not stored as a history and are not in request records. |
| Diagnostics: crash data, performance data | No | Not applicable | No | Not applicable | No crash reporting SDK ([proposal only](proposals/CRASH_REPORTING.md)). The Worker keeps one record per request with a fixed route name, status and timing, and no address, query, token, account id or position (`backend/src/log.ts`, `[observability]` in `backend/wrangler.toml`). Apple may treat these server records as diagnostics. We do not count them as collected because they say nothing about a person. The owner can still choose to declare "Performance data, not linked" if they prefer to be cautious. |
| Contact info: feedback email (user content: customer support) | No | Not applicable | No | Not applicable | The Profile Feedback row (`lib/features/profile/presentation/feedback_row.dart`) opens a `mailto:` draft in the person's own mail app (`AppConfig.feedbackUri`, `lib/core/config/app_config.dart`) through `HostSiteLauncher`. The app sends nothing itself and adds no device, location or account details (`lib/core/wording/feedback_wording.dart`). The person writes and sends the email from their mail app, so the app does not collect it. The owner reads the sender's address and message in their own mailbox, keeps them only to answer and improve the app, and deletes them on request, as the policy says ("Feedback by email" in [`PRIVACY.md`](PRIVACY.md)). Apple asks about data the app collects, so no answer is needed. If the owner prefers to be cautious, they can declare "Customer support" under User content, linked, for app functionality. |
| Purchases, financial info, health, contacts, photos, audio, browsing history, sensitive info, other | No | Not applicable | No | Not applicable | The app has none of these. Booking opens the host's own site (`lib/features/discovery/presentation/host_site_launcher.dart`) and sends nothing about the person. Payments happen on the host's site. |

Notes on third parties:

- Providers (Geoapify, Viator, Ticketmaster, Skiddle) get the rounded position
  from our Worker, not from the phone, and never get the email, account id or
  saved spots (`backend/src/providers/`).
- The map asks OpenFreeMap for tiles (`mapStyleUrl` in
  `lib/features/map/presentation/map_surface.dart`). It sees the network address
  and the tile areas, as any web map does. It gets no account data.
- Location is "not linked" because no account id travels with a search. The
  search route works without sign-in and does not read the token.

## Tracking

- App Tracking Transparency: not used. There is no `NSUserTrackingUsageDescription`
  in `ios/Runner/Info.plist`. Answer **No** to "Do you or your third-party
  partners use data for tracking".
- The only location permission text is `NSLocationWhenInUseUsageDescription` in
  `ios/Runner/Info.plist`. The app never asks for location in the background.

## Account deletion

Apps that let people create an account must let them delete it inside the app.

- **Answer:** yes, in the app. Profile has a **Delete my data** row
  (`lib/features/profile/presentation/delete_data_section.dart`, key
  `deleteMyData`). It asks for confirmation first.
- **What it does when signed in:** `MeClient.deleteAccount` (`lib/core/api/me_client.dart`)
  sends `DELETE /v1/me`. The Worker (`backend/src/index.ts`, `deleteAccount` in
  `backend/src/sync.ts`) calls the database function `delete_my_account`
  (`supabase/migrations/20261217000002_delete_my_account.sql`) with the person's
  own token. It removes their saved spots, preferences and sign-in identity.
  Only when the answer is 204 does `AppShell._deleteMyData`
  (`lib/features/shell/presentation/app_shell.dart`) clear the phone and sign
  out. If the Worker cannot do it, nothing is removed and the app says so.
- **Signed out:** the same row clears only what is on the phone.
- **In the App Store Connect account deletion box,** you can say: "Open Profile,
  then Delete my data, then confirm."

## Privacy policy URL

App Store Connect needs a public address for the policy, and the app shows the
same address in Profile.

1. Publish the page by following [`setup/PRIVACY_PAGE.md`](setup/PRIVACY_PAGE.md).
   The page is `site/privacy/index.html`, a copy of [`PRIVACY.md`](PRIVACY.md).
2. Open the address in a private browser window and check it loads without a
   sign-in. The private preview address will not work.
3. Paste the address into App Store Connect, under App Information, "Privacy
   Policy URL".
4. Set `PRIVACY_POLICY_URL` to the same address in your `config/staging.json` and
   `config/production.json` (copies of the `.example` files). The app shows the Profile link only for an `https`
   address (`AppConfig.privacyPolicyUri`). It opens through
   `lib/features/profile/presentation/privacy_policy_row.dart`.

## Things only the owner can do

The full ordered list is in the [owner launch checklist](setup/OWNER_LAUNCH.md).

Do these before the first App Store submission.

1. **Policy contact line.** Fill in the controller name and privacy email in
   `docs/PRIVACY.md`, then copy the change to `site/privacy/index.html`.
2. **Other OWNER lines in the policy.** Cloudflare transfer safeguard,
   Supabase region, and Cloudflare log days.
3. **ICO fee choice.** Do the ICO self-assessment and record paid or exempt in
   `docs/PRIVACY.md`.
4. **Page address.** Choose the address, deploy the page, and set
   `PRIVACY_POLICY_URL` (see above).
5. **Run the deletion SQL.** Run
   `supabase/migrations/20261217000002_delete_my_account.sql` in the Supabase SQL
   editor, after the earlier migration files. Until then "Delete my data" removes
   nothing for signed-in people.
6. **Enter the answers** from the table above in App Store Connect, and check
   the precise-location and diagnostics choices.
7. **Check on a phone.** Real sign-in, deletion of a test account, and that the
   Profile policy link opens. Not checked here.
