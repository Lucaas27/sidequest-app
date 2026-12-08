# Sidequest — Product

> Go off script.

Documentation index: `docs/README.md`. Product vision is in `docs/PRODUCT_VISION.md`: approved items 1 to 5 (2026-12-04); visual direction Proposed, and selectable by the software factory under the 2026-12-04 delegation (see `CLAUDE.md`). This file stays the source of truth for MVP scope, edge cases and the product decision log.

## Purpose

Sidequest helps people find something worth doing nearby. It shows activities close to the user, filtered by time, budget and mood, and each activity links to its host to book or find out more.

Decision (2026-12-04, user): this replaces the earlier quest-revealing purpose. The quest concept, the Discover/Reveal/Log flow and the bundled quest dataset are superseded. The visual design is the Stitch project `14598455322806612663` (see `DESIGN.md`).

## Users

- **Primary:** people looking for an activity near them (the Stitch design targets a city-wide, spontaneous audience).
- **Test market:** not fixed by the design. Location and city scope are open decisions.

## Redirect

- The primary action opens the activity's `bookingUrl` in the browser: Viator for experiences, Ticketmaster or Skiddle for events, and the place's own website for places. Sidequest does not take bookings itself. The button is hidden when there is no destination.
- Detail pages identify the listing source and credit provider photography. Viator, Ticketmaster and Skiddle links may earn a commission; this is disclosed beside the action and explained in Profile under "About links".
- Activities are loaded through the API, with sample data available for offline development and tests.

## Problems

- Deciding what to do takes longer than doing it.
- Activity directories give options, not decisions.
- Ideas are forgotten unless saved somewhere easy to find.

## Core loop

1. Set time, budget and mood on Discover.
2. Reveal a quest.
3. Accept, skip or save it.
4. Complete the accepted quest and see it in the Quest Log.

## Current scope (MVP)

> **Superseded 2026-12-04.** The quest scope below belongs to the earlier concept. It is kept as history. The new MVP scope is the Stitch screen list in `DESIGN.md` and the implementation issues on GitHub. Do not build from this section.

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

## Out of scope (MVP)

- Accounts, sign-in and cloud sync.
- Device location and city selection.
- Photos, reviews and social features.
- Streaks, badges, points and any gamification.
- Booking and payments.
- Multi-language support. (Dark mode, once listed here, was added in #67: it follows the device setting.)
- Solo and friend-group modes.

## Screen inventory

| Screen | Purpose |
|---|---|
| Discover | Filters, Find, Surprise me, Continue Quest card |
| Quest Reveal | Full quest card with Accept, Save, Skip |
| Active Quest | Quest details, Open in Maps, Complete, Abandon |
| Completion | Stamp animation, then back to Quest Log |
| Saved | Bookmarked quests with Start and Remove |
| Quest Log | Completed quests grouped by month |

Sheets: Replace current quest?, Abandon this quest?

## Edge cases

- **No matches:** explain, and offer one-tap relaxed filters.
- **Pool exhausted by skips:** explain, and offer to reset the session.
- **Accept while a quest is active:** ask before replacing the current quest.
- **Abandon:** confirm first. Abandoned quests are never written to the log.
- **Maps unavailable:** fall back to the browser version of the search URL.
- **Quest removed from a later dataset:** saved and logged quests keep their stored copy, so nothing breaks.

## Success measures (initial, to refine)

- Users reach an accepted quest within one minute of opening the app.
- Users return to Discover within a week of their first completion.
- Ratio of accepted to skipped quests, by mood and budget.

## Open questions

- Are the success measures trackable without analytics in the MVP? If not, we measure them through manual testing with couples.
- Is the Surprise me behaviour above right, or should it ignore time and budget too? (Current definition is in Features; change it only through a decision.)

## Decisions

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

## Backlog

Tracked on GitHub with milestones (one per theme below) and labels for type, area, priority and workflow. Dependencies are listed in each issue.

1. Foundation: theme, navigation, CI and on-demand preview.
2. Visual prototype with sample data (Discover and Quest Reveal).
3. Dataset and filtering logic.
4. Active quest and completion.
5. Persistence, Saved and Quest Log.
6. Maps integration.
7. Full curated dataset.
8. Polish and accessibility.
