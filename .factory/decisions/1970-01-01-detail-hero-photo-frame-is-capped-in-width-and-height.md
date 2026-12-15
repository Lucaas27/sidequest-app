# Detail hero photo frame is capped in width and height

Recorded 1970-01-01 by the software factory, job `9b884a11-798b-47af-989a-6fecc8daf281`.

## Context

Capping only the width left the hero's full height, so cover fit still upscaled small provider photos.

## Decision

Provider photos in the detail hero sit in a centred 5:3 frame of at most 300x180 logical px. No photo uses the placeholder or full hero.

## Consequences

Run scripts/perf/detail_layout_release.mjs (SIZES and STATES env narrow it) against a release web build for release-browser captures of the detail page.
