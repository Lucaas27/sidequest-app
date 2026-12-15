# Decision (2026-12-15): Detail lookup answers: 404 means removed, 501 means cannot check

Recorded 1970-01-01 by the software factory, job `7e569908-35f1-4e4b-8cac-05d5df3cd96f`.

## Context

The web preview and the Worker deploy separately, so the app meets old and new Workers.

## Decision

The app also treats a 404 for an id starting 'skiddle:' as ActivityLookupUnsupported, because an old Worker answers 404 for every Skiddle event. A 404 for other providers still means removed. 501 means cannot check.

## Consequences

Any new provider without lookup by id must set detailSupported = false in the Worker and be added to _noLookupPrefix in api_activity_repository.dart. Limit: 404 cannot tell a gone event from an unknown id or an unusable reply (Geoapify, Ticketmaster); a distinct error code would need an API contract change.
