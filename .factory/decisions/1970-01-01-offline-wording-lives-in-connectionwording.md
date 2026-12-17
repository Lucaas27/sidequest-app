# Offline wording lives in ConnectionWording

Recorded 1970-01-01 by the software factory, job `ac09dd6d-93ee-4df7-92ac-6d614b8ce006`.

## Context

Sign-in, Delete my data and the Saved tab each needed words for no connection.

## Decision

lib/core/wording/connection_wording.dart holds noConnection, deleteNeedsConnection and waitingToSync. DeleteResult.offline (no answer or timeout) is separate from failed (server error) and maps to DeleteDataOutcome.offline. Saved shows the waiting line only when signed in, the build syncs (SavedSpotsScreen.syncs) and SavedController.hasPending.

## Consequences

New offline text goes into ConnectionWording. SavedController.markSynced now notifies listeners.
