# Offline phone-check screens reload the page after switching the fixture to offline

Recorded 1970-01-01 by the software factory, job `b7995508-0c90-42a2-95c2-0297575cf4f2`.

## Context

Job 5 of Offline and slow network behaviour added offline pictures to phone_check.mjs.

## Decision

A screen may have then:{taps,see}: it loads normally, switches the fixture to offline mode (socket dropped for list and detail only), reloads and runs the then taps. explore-nocache uses mode offline from the start.

## Consequences

New two-step states go into the screens table with then. Pictures show the stored copy after a reload in Chromium only; never claim iPhone behaviour.
