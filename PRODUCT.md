# Sidequest — Product

> Go off script.

This is the current MVP scope. See [the documentation index](docs/README.md), [product vision](docs/PRODUCT_VISION.md), and the approved four-tab [Stitch design](DESIGN.md). Earlier quest specifications below are history, not instructions to build.

## Purpose and users

Sidequest helps adults discover activities nearby, decide what to do, and visit the provider to learn more or book. The market is the United Kingdom: prices are in GBP, distances in kilometres, and the market time zone is Europe/London. Device location is the intended starting point; London is the fallback until a city is selected when location is off, denied or unavailable ([#83](https://github.com/Lucaas27/sidequest-app/issues/83), [#92](https://github.com/Lucaas27/sidequest-app/issues/92)).

## Approved activity discovery MVP

The current Stitch navigation has four tabs: **Explore**, **Mood Quiz**, **Saved**, and **Profile**. Explore offers activity discovery, search and filters for time, budget, mood and distance; the quiz applies mood, budget and distance to those filters. Map Explorer shows activities on a map. Activity details show available facts, source and photo credits, and a provider link when one exists. Booking happens on the provider's site, not in Sidequest; applicable affiliate links are disclosed. Saved spots can be revisited, and the profile identifies an anonymous user as **Guest**.

The approved user-data backend is Supabase Auth and Supabase Postgres; Cloudflare Workers and KV remain the activity API and cache. The 2026-12-08 owner decision in [#83](https://github.com/Lucaas27/sidequest-app/issues/83) supersedes Firebase and D1 user-storage choices. `supabase_flutter` is approved; new paid services, additional SDKs, production changes and account provisioning require owner approval.

## Scope and delivery checklist

A checked item describes approved scope or existing code, not proof of a live service or phone test.

- [x] Activity feed, filters, quiz, map, details and four-tab navigation exist with sample data ([#59](https://github.com/Lucaas27/sidequest-app/issues/59), [#60](https://github.com/Lucaas27/sidequest-app/issues/60), [#61](https://github.com/Lucaas27/sidequest-app/issues/61), [#62](https://github.com/Lucaas27/sidequest-app/issues/62), [#63](https://github.com/Lucaas27/sidequest-app/issues/63), [#66](https://github.com/Lucaas27/sidequest-app/issues/66)).
- [x] Local saved spots, Guest profile, provider links and an activity API integration have code ([#95](https://github.com/Lucaas27/sidequest-app/issues/95), [#105](https://github.com/Lucaas27/sidequest-app/issues/105), [#94](https://github.com/Lucaas27/sidequest-app/issues/94), [#91](https://github.com/Lucaas27/sidequest-app/issues/91)). Sample data remains available for development and tests.
- [ ] Automatic device location and city fallback, live search and filters, and live map results remain tracked in [#92](https://github.com/Lucaas27/sidequest-app/issues/92), [#93](https://github.com/Lucaas27/sidequest-app/issues/93) and [#103](https://github.com/Lucaas27/sidequest-app/issues/103).
- [ ] Supabase guest sign-in and user-data sync are tracked in [#96](https://github.com/Lucaas27/sidequest-app/issues/96) and [#97](https://github.com/Lucaas27/sidequest-app/issues/97); saved-spot sync removal is tracked in [#167](https://github.com/Lucaas27/sidequest-app/issues/167).
- [ ] Account and provider setup and a real iPhone check with live data are separate work ([#170](https://github.com/Lucaas27/sidequest-app/issues/170), [#171](https://github.com/Lucaas27/sidequest-app/issues/171), [#172](https://github.com/Lucaas27/sidequest-app/issues/172), [#112](https://github.com/Lucaas27/sidequest-app/issues/112)). Fixture tests and implemented code do not establish live or device verification.
- [ ] Push notifications are deferred ([#98](https://github.com/Lucaas27/sidequest-app/issues/98)); a Firebase-free crash-reporting recommendation is Proposed and waiting for the owner ([`docs/proposals/CRASH_REPORTING.md`](docs/proposals/CRASH_REPORTING.md), [#113](https://github.com/Lucaas27/sidequest-app/issues/113)). Usage analytics are not in the MVP ([#106](https://github.com/Lucaas27/sidequest-app/issues/106)).
- [ ] The old quest reveal, acceptance, completion and quest log flow is superseded. Booking and payments in the app are outside the MVP.

## Distribution

The approved initial route is iPhone installation from Xcode on the owner's Mac using a free personal team ([#106](https://github.com/Lucaas27/sidequest-app/issues/106), [#109](https://github.com/Lucaas27/sidequest-app/issues/109)). The app must be reinstalled after seven days; push delivery is unavailable and App Attest is expected to be unavailable on that team. Push is deferred and API protection is being reconsidered without Firebase ([#98](https://github.com/Lucaas27/sidequest-app/issues/98), [#99](https://github.com/Lucaas27/sidequest-app/issues/99)). TestFlight requires a later paid-team decision. Public launch is a later decision, with trademark clearance still open ([#72](https://github.com/Lucaas27/sidequest-app/issues/72)).

## Historical quest specification — superseded

The following section records the earlier quest concept. It is not the current MVP, screen inventory, scope, or backlog. The activity discovery decisions above replace conflicting statements.

**Quest categories**

- **Anywhere quests:** doable at home or without relying on location.
- **Explore quests:** open a Google Maps "near me" search. No device location permission and no city selection.

**Quest content**

- Bundled JSON dataset, drafted once by an LLM and manually reviewed.
- Fields: `id`, `title`, `description`, `category`, `durationMinutes` (range), `costTier` (free / low / medium), `moodTags` (fixed vocabulary), `bonusChallenge` (optional), `mapsQuery` (Explore only).
- Mood vocabulary (fixed, seven tags): `chilled`, `playful`, `adventurous`, `romantic`, `curious`, `creative`, `energetic`. Any other tag is invalid.
- Quests describe a behaviour or a type of place. They never name a specific venue.

**Features**

- Discover: time, budget and mood filters; "Find a quest" and "Surprise me".
- **Surprise me:** applies the time and budget filters (unset means any) and ignores mood. It picks one eligible quest at random, excluding session skips and the quest shown immediately before. If nothing is eligible, it shows the same no-match state as Find.
- Quest Reveal: accept, skip or save.
- Active quest: one at a time. A Continue Quest card appears on Discover.
- Skipped quests do not repeat within a session.
- Saved: bookmarked quests.
- Quest Log: completed quests with completion dates, stored locally.
- Completion: a single tap. No photos or proof.

**Navigation:** three tabs (Discover, Saved, Quest Log). Discover is always the launch screen.

**Storage:** local only, via `shared_preferences` (using `SharedPreferencesAsync` where appropriate). Persistence is verified with integration tests on real storage, plus real-device checks.

### Historical: Out of scope (MVP)

- Accounts, sign-in and cloud sync.
- Device location and city selection.
- Photos, reviews and social features.
- Streaks, badges, points and any gamification.
- Booking and payments.
- Multi-language support. (Dark mode, once listed here, was added in #67: it follows the device setting.)
- Solo and friend-group modes.

### Historical: Screen inventory

| Screen | Purpose |
|---|---|
| Discover | Filters, Find, Surprise me, Continue Quest card |
| Quest Reveal | Full quest card with Accept, Save, Skip |
| Active Quest | Quest details, Open in Maps, Complete, Abandon |
| Completion | Stamp animation, then back to Quest Log |
| Saved | Bookmarked quests with Start and Remove |
| Quest Log | Completed quests grouped by month |

Sheets: Replace current quest?, Abandon this quest?

### Historical: Edge cases

- **No matches:** explain, and offer one-tap relaxed filters.
- **Pool exhausted by skips:** explain, and offer to reset the session.
- **Accept while a quest is active:** ask before replacing the current quest.
- **Abandon:** confirm first. Abandoned quests are never written to the log.
- **Maps unavailable:** fall back to the browser version of the search URL.
- **Quest removed from a later dataset:** saved and logged quests keep their stored copy, so nothing breaks.

### Historical: Success measures (initial, to refine)

- Users reach an accepted quest within one minute of opening the app.
- Users return to Discover within a week of their first completion.
- Ratio of accepted to skipped quests, by mood and budget.

### Historical: Open questions

- Are the success measures trackable without analytics in the MVP? If not, we measure them through manual testing with couples.
- Is the Surprise me behaviour above right, or should it ignore time and budget too? (Current definition is in Features; change it only through a decision.)


## Historical decision log

Earlier decisions are retained as a record; the current scope and the 2026-12-08 owner decision above supersede conflicts.

| Date | Decision | Reason |
|---|---|---|
| 2026-12-02 | Start with couples; solo and groups later | Clear, narrow first audience |
| 2026-12-02 | Decision-first, not a directory | Reduces choice fatigue |
| 2026-12-02 | Bundled JSON dataset, LLM-drafted and manually reviewed | No paid APIs or backend |
| 2026-12-02 | No venue names in quests | Avoids stale or invented places |
| 2026-12-02 | Explore quests use a Maps "near me" search | Avoids location permission and paid APIs |
| 2026-12-02 | Local-only storage, no accounts | Keeps the MVP small |
| 2026-12-02 | Quest Log records completions only | Honest record, no gamification yet |
| 2026-12-02 | Manchester as the test market, not a limit | Local knowledge helps curation |
| 2026-12-02 | Urban Adventure visual identity | Contemporary urban lifestyle brand (see DESIGN.md) |
| 2026-12-02 | Riverpod, shared_preferences, feature-first folders | Testable structure, simple to learn |
| 2026-12-02 | Build a visual prototype before core logic | Validate the interface early |
| 2026-12-02 | Urban Adventure replaces the earlier forest/lime direction | Better fit for younger urban audience |
| 2026-12-02 | Persistence tested with real-storage integration tests (option A) | Catches real platform behaviour that mocks hide |
| 2026-12-02 | Flutter builds and tests run in GitHub Actions (x64); no unofficial Flutter SDK on the ARM64 VPS | Official toolchain only; VPS infrastructure unchanged |
| 2026-12-02 | Web previews built on demand and served privately over Tailscale | Conserves CI usage; keeps previews private |
| 2026-12-03 | Mood vocabulary: chilled, playful, adventurous, romantic, curious, creative, energetic | Fixed set for validation and filtering; resolves the open question |
| 2026-12-03 | Icons: Lucide outline set | Consistent outline style without Material defaults. Package recommended: `lucide_icons_flutter` 4.0.5 (MIT wrapper, Lucide ISC artwork); pending approval before implementation |
| 2026-12-03 | Preview is temporary and started or stopped on request from Paseo, bound only to the VPS Tailscale address, with no persistent service | Keeps the VPS unchanged; you don't need to SSH in |
| 2026-12-03 | Issue #4 is labelled device-check (iPhone verification over Tailscale) | Preview must be checked on a real device |
| 2026-12-02 | Golden tests compare against approved baselines only | Visual changes need explicit review |
| 2026-12-02 | Surprise me uses time and budget filters, ignores mood, avoids repeats | Predictable, testable behaviour |
| 2026-12-02 | Maps and native persistence need real-device verification | Emulators and mocks don't cover these |
| 2026-12-07 | Profile preference toggles stay enabled while stored values load; a toggle or reset made before the load finishes is kept, and the load only fills in preferences the user hasn't touched (#81) | The user's tap never flips back under them, with no disabled state on start-up |
| 2026-12-02 | Avoid unnecessary packages and architecture | Keeps the MVP small and learnable |
| 2026-12-04 | Approved: Sidequest is a premium, playful lifestyle and experience discovery app for adults, encouraging curiosity, spontaneity and adventure; experience first, configuration second | Approved by the user. Visual expression is Proposed in `docs/DESIGN_DIRECTION.md` |
| 2026-12-04 | Approved as an ambition only: contextual, location-aware quest recommendations. Not approval to implement or to commit to any backend architecture; each feature needs its own approved issue | Long-term direction set by the user. Current scope unchanged |
| 2026-12-04 | Still reserved to the user: golden baseline regeneration, production licensing choices (imagery, fonts), new dependencies, and genuine device checks that browser testing cannot show | Set by the user when delegating visual decisions to the software factory (rules in `CLAUDE.md`). Other product decisions are unchanged |
