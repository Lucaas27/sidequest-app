# Repo notes

- Flutter 3.50.1 stable. `flutter pub get`, then `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed .`.
- `bash factory/checks.sh` runs CI's steps plus the factory Python tests (needs python3.13).
- Imports are `package:material_ui/material_ui.dart`, not `flutter/material.dart` (deprecated, lint fails).
- Web preview: `flutter run -d web-server --web-port <p> --web-hostname 127.0.0.1 </dev/null`. Flutter web draws a canvas: run `document.querySelector('flt-semantics-placeholder').click()` through `agent-browser eval`, then `snapshot -i` finds the buttons.
- `dart format` rewrites files while you work; re-read a file before a second edit.
- Adding a plugin changes the tracked `GeneratedPluginRegistrant` files: commit them.
- Navigation to sub-screens goes through functions in `discovery_destinations.dart`.
- Map Explorer: key from `--dart-define=MAPS_API_KEY`; empty means `FallbackMapSurface` (tests, web, CI). See `docs/MAPS_API_KEY.md`.
- Tests that tap chips in horizontal scrollers need `ensureVisible` first.
- `Activity` optional facts are nullable (duration, groupSize, skillLevel, inclusions, hostVerified, statusLine, imageUrl...). Screens hide them; `test/features/activities/bare_activity.dart` is the all-null fixture. Prices go through `activity_format.dart` (`formatPrice`, `formatPriceLine`), never `$` by hand.
- Any `ActivityRepository` fake must implement `search(ActivityQuery)`. `ActivityQuery.matches` is the one filter rule; `FilterState.toQuery()` converts the Filters sheet state.
- Saved spots persist through `SavedController(storage).load()` (key `saved.activities`, snapshots via `activities/data/activity_snapshot.dart`). In-memory prefs leak between tests of one file: reset `SharedPreferencesAsyncPlatform.instance` in `setUp` for tests that save spots.
- Browser check of a state the sample repo can't produce: use a throwaway `lib/main_check.dart` with a fake `ActivityRepository` (`flutter run -t`), delete it before committing. The web-server run has no hot reload: restart it after edits.
- Kinds: `Activity.kind` (experience/event/place) drives `cardMetaLine`, `categoryLabel` and the detail facts card in `activity_format.dart` / `activity_detail_screen.dart`. Events use `venue`, `startsAt`, `endsAt`; places use `openingHours` (`OpeningHours.statusAt(now)`); time slots with `startsAt` get a date selector. Dates and times go through `MaterialLocalizations` (no `intl` dependency), so they follow the device locale and zone.
- Sample repo is `static final` (dates are relative to today) and holds experiences plus one event and one place. Tests that count activities or check filter results use `test/features/activities/experience_samples.dart` (`ExperienceSampleRepository`), not the full sample repo.
- agent-browser in zsh: wrap it in a function (`ab(){ agent-browser --session X "$@"; }`); a `$A` variable holding the command doesn't split. Refs change after each navigation, and `scroll up` may not scroll the feed back: reopen the URL instead.
<<<<<<< HEAD
- Secret scanning: gitleaks (pinned 8.30.1 in CI `secret-scan` job), config `.gitleaks.toml`, hook `scripts/hooks/pre-commit` (`git config core.hooksPath scripts/hooks`), policy in `docs/SECRETS.md`. Not preinstalled: download the release tarball and verify its checksum. Always pass `--redact`. To test a fake key, build it at runtime (never write a key-shaped string into a tracked file).
- Never `git reset --hard` with staged-but-uncommitted work: it deletes it (recover via `git reflog`).
=======
- Profile data: `RecentlyViewedController` (key `recent.activities`, limit 10, recorded by `openActivityDetail(recent:)`) and `VibeDefaultsController` (key `profile.vibeDefaults`; moods, budget, distance only) live in `profile/application/`. `AppShell` owns them and applies stored defaults to the feed on start if filters are untouched. `showDefaultsSheet` is the Filters sheet in defaults mode.
- Browser: clicks on widgets inside a bottom sheet are "covered" by the scrim node; use `agent-browser mouse move/down/up` at coordinates from a screenshot.
>>>>>>> origin/main
