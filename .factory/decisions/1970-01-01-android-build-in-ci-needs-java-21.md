# Android build in CI needs Java 21

Recorded 1970-01-01 by the software factory, job `f0712d40-8398-4b90-a7bd-1550ebb40ccc`.

## Context

maplibre_gl 0.28 compiles with Java 21. CI had no Android build before.

## Decision

ci.yml has an android-build job on ubuntu with actions/setup-java@v6 (temurin 21) and flutter build apk --debug, with no keys or signing.

## Consequences

Changes to android/, pubspec dependencies or native plugins must keep this job green. iOS deployment target is 15.5 for MapLibre; keep it at least that.
