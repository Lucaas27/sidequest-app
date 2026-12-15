# Decision (2026-12-15): Measure web startup with scripts/perf/measure_startup.mjs

Recorded 1970-01-01 by the software factory, job `56a2e96e-9596-4570-91d4-a172a86fb94d`.

## Context

The staging API sits behind Cloudflare Access and cannot be called from a job, and earlier measurements were not comparable.

## Decision

Use scripts/perf/measure_startup.mjs (see docs/WEB_STARTUP.md): build with API_BASE_URL=https://127.0.0.1:8443, 390 px, 4x CPU, 9 Mbps, 170 ms, brotli, a 150 ms stand-in API, London picked in the first-visit dialogs, three cold runs, median reported.

## Consequences

Compare before and after on the same machine only. Record results in docs/WEB_STARTUP.md.
