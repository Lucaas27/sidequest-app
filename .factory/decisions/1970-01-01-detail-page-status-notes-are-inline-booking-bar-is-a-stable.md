# Detail page status notes are inline, booking bar is a stable full-width button

Recorded 1970-01-01 by the software factory, job `9b884a11-798b-47af-989a-6fecc8daf281`.

## Context

Owner feedback on the iPhone preview: the Get tickets button looked displaced and banners interrupted the page.

## Decision

The detail page shows removal, failed lookup, unverified availability and offline as one short inline note under the title facts (key statusNote). The booking bar is a column: price and time line, a full-width button of at least 52 px, then the quiet commission line. The provider photo in the detail hero is drawn at most 360 px wide.

## Consequences

Do not bring back MaterialBanner or a card for detail status. New status text goes into _StatusNote. A confirmed removal still hides the bar.
