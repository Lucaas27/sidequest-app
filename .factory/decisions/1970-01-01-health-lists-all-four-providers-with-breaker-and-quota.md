# Health lists all four providers with breaker and quota

Recorded 1970-01-01 by the software factory, job `1a687322-a368-49cb-abe5-ff7ca0cfa6f2`.

## Context

Job 4 of API protection made /v1/health useful for monitoring.

## Decision

/v1/health always lists viator, ticketmaster, skiddle and geoapify: status off when the key is missing, degraded when activity:circuit:<id> is in the future, else ok, plus breaker and quota {used, limit} for the UTC day from readProviderState. activity:degraded:<id> holds the first failure time, set only if absent and deleted on success. The Store interface now needs delete.

## Consequences

New providers must be added to the keys table in index.ts. ProviderHealth requires breaker and quota. Quota counts are approximate.
