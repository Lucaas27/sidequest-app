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
