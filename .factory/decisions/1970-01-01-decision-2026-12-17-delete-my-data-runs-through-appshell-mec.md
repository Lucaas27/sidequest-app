# Decision (2026-12-17): Delete my data runs through AppShell, MeClient.deleteAccount and per-controller clear()

Recorded 1970-01-01 by the software factory, job `9038424e-5794-4b5d-90e4-0c637c15a1de`.

## Context

Job 4 of the privacy goal added the Profile action that deletes the account and the phone's data.

## Decision

MeClient.deleteAccount() returns DeleteResult (deleted on 204, signedOut on 401 after one refresh, unavailable on 404/405/501/503, failed otherwise) and never throws. AppShell takes an optional meClient (built in main.dart only for the api source with accounts) and owns _deleteMyData: signed out clears the phone only; signed in clears only after deleted, then signs out. Clearing calls clear() on SavedController, RecentlyViewedController, VibeDefaultsController, PreferencesController and LocationController, plus SavedSync.stop() and PreferencesSync.stop(). clear() never raises changeSerial, so nothing is sent to an account. The button is in lib/features/profile/presentation/delete_data_section.dart.

## Consequences

Any new stored data must get a clear() call in AppShell._clearDeviceData and a key in test/features/profile/delete_my_data_test.dart. A TextButton that is only as wide as its text is not found by phone_check.mjs taps, so the row is full width.
