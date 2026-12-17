# scripts/perf fixture ports can be moved with FIXTURE_APP_PORT

Recorded 1970-01-01 by the software factory, job `3dffbb4a-7867-4ef1-89d0-33a2f771eb51`.

## Context

Port 8443 can be held by another process on the factory machine.

## Decision

fixture.mjs reads FIXTURE_APP_PORT and FIXTURE_IMAGE_PORT (defaults 8443 and 8444). The web build must use API_BASE_URL=https://127.0.0.1:<that port>. The fixture also answers GET /v1/me/saved with an empty list; scripts/perf/saved_sync_release.mjs checks the signed-out Saved tab.

## Consequences

Rebuild the web app when you change the port.
