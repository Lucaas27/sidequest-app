# Sidequest: product vision

Status: mixed. Each item is labelled.

- **Approved (2026-12-04):** product items 1 to 5 below. Items 1 to 3 are the product identity, item 4 is a long-term ambition, item 5 is current scope.
- **Proposed:** all visual and design direction (feel expression, colours, typography, layouts, imagery, components). See `DESIGN_DIRECTION.md`.
- **Approved (MVP, from `PRODUCT.md`):** who it is for in the MVP and the current scope.

> **Caveat on item 4.** Location-aware recommendations are an approved product ambition only. This is not approval to start implementation, and it does not commit to any backend architecture. Each such feature needs its own approved issue. Current scope is unchanged.

## Approved product vision

1. **Identity:** Sidequest is a premium, playful lifestyle and experience discovery application.
2. **Audience and spirit:** the experience is designed for adults and encourages curiosity, spontaneity and adventure.
3. **Priority:** experience comes first, configuration second.
4. **Long-term ambition:** contextual, location-aware quest recommendations. Ambition only; see the caveat above.
5. **Current scope:** unchanged. No backend, external APIs, location integrations, AI generation or new features. Detail in `PRODUCT.md`.

## Who it is for

- **Approved (MVP, from `PRODUCT.md`):** younger couples who struggle to decide what to do together. Test market: Manchester. The app is not restricted to one city.
- **Proposed (later):** solo users, then friend groups. Recorded in `PRODUCT.md` as out of scope for the MVP.

## Feel expression

**Proposed.** This is how the approved identity might look and sound. None of it is a requirement until a visual direction is selected: by the user, or by the software factory under the 2026-12-04 delegation (`CLAUDE.md`).

- Premium, but approachable.
- Playful, but for adults.
- Adventurous, without being only about the outdoors.
- Spontaneous, curious and expressive.
- Distinctive and memorable.
- Simple and intuitive.

Sidequest should not feel like a questionnaire, a productivity tool, a tourist directory, a children's game or a generic app with default Material styling.

**Inspiration (do not copy):** Airbnb's aspirational discovery, Headspace's personality, AllTrails' exploration and editorial lifestyle design.

## Long-term direction

Item 4 above is the approved ambition. The wording about how it may appear in the app is **Proposed**: over time, Sidequest could draw on the user's surroundings. It is not part of the current scope.

## Current scope

**Approved (item 5, from `PRODUCT.md`).** The MVP is the local quest catalogue:

- Bundled quest data. No backend.
- No external APIs, no device location, no city selection.
- No AI generation of quests at runtime.
- No features beyond the MVP scope in `PRODUCT.md`.

Future ideas must be recorded in this document or in `docs/DECISIONS.md` before anyone builds them. Layouts may leave room for them where that is cheap, but nothing is built.

## Experience principles

1. **Approved (item 3):** experience first, configuration second.

**Proposed** (design expression of the approved identity):

2. Clear visual and action hierarchy.
3. One primary action per screen.
4. Adult playfulness.
5. Intentional colour.
6. Expressive typography.
7. Consistent spacing and components.
8. Accessible contrast and touch targets.
9. Mobile first.
10. Meaningful visual content.
11. Avoid complexity.
12. Accommodate future features without building them.

## Related documents

- Product scope, edge cases and decision log: [`PRODUCT.md`](../PRODUCT.md).
- How it should look and feel in the interface: [`DESIGN_DIRECTION.md`](DESIGN_DIRECTION.md).
- Screen-by-screen behaviour: [`SCREEN_SPECIFICATIONS.md`](SCREEN_SPECIFICATIONS.md).
