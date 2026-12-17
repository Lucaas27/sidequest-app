# Saved spot sync runs from SavedSync with a SyncClient, and stays local on 404, 501 and 503

Recorded 1970-01-01 by the software factory, job `3dffbb4a-7867-4ef1-89d0-33a2f771eb51`.

## Context

Job 5 of saved spot sync connected the phone's saved list to the Worker's /v1/me/saved routes.

## Decision

lib/core/api/sync_client.dart returns a status (ok, signedOut, unavailable, rejected, failed) and never throws; 404/501/503 are unavailable, 400 is rejected (not retried), other errors are failed. lib/features/discovery/application/saved_sync.dart pushes every pending change, merges the account list, then marks sent changes done. It runs after load, on sign-in, on resume and 2 s after a change, and retries after 5 s, 30 s and 2 min, then waits for resume. AppShell takes an optional syncClient; main.dart builds one only for the api source with an address and accounts available.

## Consequences

Preferences sync should reuse SyncClient's request path. Spots saved before changes were tracked go up at time 0, so the account's version wins. Pending changes stay on the phone after sign-out and go to whichever account signs in next. Tests use testWidgets with tester.pump for timers because fake_async is not a dependency.
