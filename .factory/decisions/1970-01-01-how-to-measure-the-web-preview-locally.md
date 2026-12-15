# How to measure the web preview locally

Recorded 1970-01-01 by the software factory, job `f2d3bc50-6b95-4643-99a3-ac2a1790920a`.

## Context

Only headless Chromium exists here. API_BASE_URL must be https.

## Decision

Build with flutter build web --release --dart-define=ACTIVITY_SOURCE=api and an https API_BASE_URL, serve it from a small https server (self-signed) that forwards /v1/* to staging, drive it with Playwright over CDP throttling, and turn on Flutter semantics by clicking flt-semantics-placeholder.

## Consequences

Restart the server after each rebuild: a stale server serves the old build and gives false after-results.
