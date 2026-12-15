# Decision (2026-12-15): Discover shows one featured photo and compact rows

Recorded 1970-01-01 by the software factory, job `0f9ada62-235f-4164-b8ab-ee264ba031bd`.

## Context

A blurry large photo appeared on the iPhone preview, and every card downloaded its full photo at once.

## Decision

On the plain feed (no filter, category or search) pickFeatured picks the first of the first 8 events whose provider-stated photo size (Activity.featuredImage) is at least the frame size times min(dpr,2) with a shape of 1.2 to 2.2. All other events are compact rows with a thumbnail (thumbnailUrl, else imageUrl). The list order is not changed except that the featured event is shown above it. A featured photo that fails to load drops that event to the compact list.

## Consequences

Providers send thumbnailUrl and featuredImage (url, width, height) only when they know them: Ticketmaster from its images list, Viator from variants (featured >= 720 wide), Skiddle thumbnail only. Skiddle never features because it states no size. The feed list is a lazy sliver list, so tests that look for a card far down must scroll or use a tall view, and need a pump after ensureVisible.
