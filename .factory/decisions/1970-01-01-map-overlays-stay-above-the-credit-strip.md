# Map overlays stay above the credit strip

Recorded 1970-01-01 by the software factory, job `f0712d40-8398-4b90-a7bd-1550ebb40ccc`.

## Context

The OpenFreeMap credit line is a strip of height mapCreditHeight (16) at the bottom of the real map, above the phone's safe area.

## Decision

Overlays at the bottom of Map Explorer are positioned at max(16, mapCreditHeight) plus MediaQuery bottom padding, so they never cover the credit.

## Consequences

New bottom overlays on the map must use the same offset. MapLibre's own attribution button stays off because MapCreditLine replaces it.
