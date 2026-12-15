# Detail page keeps known details on screen

Recorded 1970-01-01 by the software factory, job `7e569908-35f1-4e4b-8cac-05d5df3cd96f`.

## Context

The detail page used to replace itself with a full-screen spinner, then an error page, while it re-checked the activity.

## Decision

The page shows the activity it was given at once and re-checks in the background (thin progress bar). A failed check shows a banner with Try again and keeps the booking button. A confirmed removal shows 'No longer listed' and hides the booking button.

## Consequences

New detail states must not hide known details or invent availability. Tests are in test/features/discovery/saved_persistence_test.dart.
