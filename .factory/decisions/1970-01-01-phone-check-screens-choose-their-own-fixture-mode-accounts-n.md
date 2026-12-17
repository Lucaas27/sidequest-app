# Phone check screens choose their own fixture mode; accounts need --accounts

Recorded 1970-01-01 by the software factory, job `62afb195-27d2-4542-81c0-e99043b0ce7d`.

## Context

Job 1 of the live-staging walk-through extended scripts/perf/phone_check.mjs.

## Decision

Each screen in phone_check.mjs may set a mode (normal, empty, error, slow) that fixture.mjs reads per request via options.mode(); --mode overrides all screens. --accounts builds with fake Supabase settings pointing at the fixture (key derived at run time from a hash, never in a file) and enables the signin screen, which a plain all-screens run leaves out. --api-url (https origin only) builds against a real API and turns the fixture's /v1 and /auth/v1 answers off.

## Consequences

New states go into the screens table with a mode. In slow mode the page does not wait for the list (the 20 s answer outlasts the app's own timeout). Options that change the build make a new build.
