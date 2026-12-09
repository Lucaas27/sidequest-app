# Sidequest: product vision

The approved identity is a premium, playful activity discovery app for adults that encourages curiosity, spontaneity and adventure, with experience before configuration. The current MVP and later owner decisions are recorded in [`PRODUCT.md`](../PRODUCT.md).

The MVP helps people discover UK activities through device location or a city fallback, filters and a mood quiz, a map, details and provider links, saved spots and a Guest profile. Supabase Auth and Postgres are approved for user data; Cloudflare Workers and KV serve the activity API. These decisions supersede the earlier local quest catalogue and no-location scope ([#83](https://github.com/Lucaas27/sidequest-app/issues/83)). The four-tab Stitch design is authoritative ([`DESIGN.md`](../DESIGN.md)).

Location-aware recommendations beyond the approved discovery features remain a long-term ambition, not approval for additional features. See the scope checklist in [`PRODUCT.md`](../PRODUCT.md) for outstanding implementation and live-device verification.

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

## Experience principles

1. **Approved:** experience first, configuration second.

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
- Approved current design: [`DESIGN.md`](../DESIGN.md). Earlier design direction is historical: [`DESIGN_DIRECTION.md`](DESIGN_DIRECTION.md).
- Earlier quest screens (historical): [`SCREEN_SPECIFICATIONS.md`](SCREEN_SPECIFICATIONS.md).
