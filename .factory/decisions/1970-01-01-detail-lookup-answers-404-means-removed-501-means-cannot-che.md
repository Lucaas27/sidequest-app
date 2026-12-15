# Detail lookup answers: 404 means removed, 501 means cannot check

Recorded 1970-01-01 by the software factory, job `7e569908-35f1-4e4b-8cac-05d5df3cd96f`.

## Context

Skiddle has no lookup by id, so its detail() returned null and the Worker sent 404, which the app showed as 'No longer listed' beside a live Get tickets button.

## Decision

A provider sets detailSupported = false when it cannot look an event up. The Worker then answers 501 not_implemented and never 404. The app throws ActivityLookupUnsupported for 501 and keeps the details it has with no warning. Only a 404 from a provider that can look events up is a confirmed removal.

## Consequences

A new provider without a detail endpoint must set detailSupported = false. Never return null from detail() to mean 'not looked up'. Deploy the Worker before or with the app.
