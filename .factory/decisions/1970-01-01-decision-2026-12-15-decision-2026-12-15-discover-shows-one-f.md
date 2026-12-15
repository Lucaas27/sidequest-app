# Decision (2026-12-15): Decision (2026-12-15): Discover shows one featured photo and compact rows

Recorded 1970-01-01 by the software factory, job `0f9ada62-235f-4164-b8ab-ee264ba031bd`.

## Context

Review of PR 236 said a later result must not be promoted past the first ranked result.

## Decision

pickFeatured looks only at the first result of the plain feed. If its provider-stated photo is sharp enough it is featured; otherwise, or if the photo fails to load, the first result stays a compact row at the top. Results 2 and later are never featured.

## Consequences

There is no lookahead constant. Tests and goldens use a sharp photo on the first result for the featured case. Release evidence comes from scripts/perf/discover_photos_release.mjs, which compares main and a branch on the same fixture.
