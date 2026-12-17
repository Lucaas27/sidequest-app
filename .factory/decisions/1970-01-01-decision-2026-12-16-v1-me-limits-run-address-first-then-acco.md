# Decision (2026-12-16): /v1/me limits run address first, then account

Recorded 1970-01-01 by the software factory, job `91597f68-ba75-4dd1-935a-f5227088b71a`.

## Context

Job 2 of API protection added the per-account limit.

## Decision

The /v1/me branch applies RATE_LIMIT_PUBLIC by CF-Connecting-IP before verifyBearer, then RATE_LIMIT_ACCOUNT by the verified sub after a valid token (30 per 60 s, namespaces 1004 to 1006). Both give the same 429 from rateLimited() in index.ts.

## Consequences

New private routes under /v1/me inherit both limits. The sub only goes to the limiter, never to a response or log. backend/README.md 'API protection' lists the numbers.
