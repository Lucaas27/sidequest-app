# Decision (2026-12-15): Smoke-test the pruned web build with scripts/perf/smoke_release.mjs

Recorded 1970-01-01 by the software factory, job `56a2e96e-9596-4570-91d4-a172a86fb94d`.

## Context

Pruning edits the release files, so it needs a check of the real artifact, not only unit tests.

## Decision

smoke_release.mjs runs the pruned build through a cold first visit and a reload against a fixture (one real photo on a second origin, one missing photo, a known host link that is captured). It fails on any 404, request failure or console error outside the photo host.

## Consequences

Run it after any change to the prune script or the web build. Flutter 3.50's service worker is a stub with no precache list; AssetManifest.bin still names the pruned fonts but nothing fetches them.
