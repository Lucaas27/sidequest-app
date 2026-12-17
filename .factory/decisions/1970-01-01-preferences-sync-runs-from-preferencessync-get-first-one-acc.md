# Preferences sync runs from PreferencesSync, GET first, one account blob

Recorded 1970-01-01 by the software factory, job `2220d47a-f478-410f-9c64-07cc06cc0ef0`.

## Context

Job 6 of sync: location setting and default moods, budget and distance follow the account.

## Decision

PreferencesController and VibeDefaultsController each keep a stored changedAt (keys profile.locationServices.changedAt, profile.vibeDefaults.changedAt), a changeSerial for person-made changes, and merge(server, at) where a strictly newer time wins. lib/features/profile/application/preferences_sync.dart reads the account copy first, merges it, then PUTs the phone's copy when a change is pending (stored flag profile.sync.pending) or newer. Server price and distance are taken only when currency and distanceUnit match launchMarket; moods and location always. Same triggers and backoff as SavedSync; AppShell owns both. Preferences are one blob, so the last writer wins for the whole set.

## Consequences

New synced preference fields go into SyncedPreferences and both merge methods. A merge never raises changeSerial, so it is never sent back. Defaults merged from the account after start show in the defaults sheet but are not applied to the open feed.
