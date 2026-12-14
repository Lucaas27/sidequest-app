# Private route guard order and error shape

Recorded 1970-01-01 by the software factory, job `5e67728b-25a3-4a2f-b1a2-15b23c0de795`.

## Context

Phase 3 adds token checks on /v1/me routes in the Worker.

## Decision

The guard in backend/src/index.ts runs before any /v1/me route, including planned ones that return 501. Errors use the existing body {error:{code,message}} with codes 'unauthorized' (401) and 'auth_not_configured' (503).

## Consequences

Later /v1/me routes use verifyBearer's sub inside the Worker only. Tests for them need a SUPABASE_URL and a fake JWKS fetch (see backend/test/auth.test.ts).
