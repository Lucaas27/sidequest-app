# Saved routes answer with the stored row and use the publishable key from repository variables

Recorded 1970-01-01 by the software factory, job `39a9740b-88c1-405a-ae34-8e128c7e774d`.

## Context

Job 2 of saved spot sync added /v1/me/saved routes in backend/src/sync.ts.

## Decision

PUT and DELETE call rpc apply_saved_change and answer 200 with the stored item, so an older change shows the newer stored one. DELETE takes changedAt in the body or the query. SUPABASE_PUBLISHABLE_KEY is a plain var filled by deploy-config.ts from SUPABASE_PUBLISHABLE_KEY_STAGING and _PRODUCTION (secret-looking keys refused). A missing key gives 503 sync_not_configured; any other database failure gives 502 internal with no database text.

## Consequences

The preferences routes should reuse sync.ts and the same error mapping. The owner must set the two repository variables before saved routes work.
