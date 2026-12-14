# Tests always get the offline map

Recorded 1970-01-01 by the software factory, job `f0712d40-8398-4b90-a7bd-1550ebb40ccc`.

## Context

The map is now MapLibre, which needs a platform view and the network. Widget tests build the map directly and through AppShell.

## Decision

test/flutter_test_config.dart sets useFallbackMapSurface = true, so defaultMapSurface returns FallbackMapSurface in every test. A test that needs the real choice sets it to false and restores it with addTearDown, and never pumps MapLibreMapSurface.

## Consequences

New map tests need no surfaceBuilder override. Never pump MapLibreMapSurface in a test.
