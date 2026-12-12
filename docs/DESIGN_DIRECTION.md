> **History.** This document is kept as history. It describes the superseded quest concept (see `PRODUCT.md`), and it is superseded by `DESIGN.md` and the Stitch design (`design/stitch.json`). Do not build from it.

# Sidequest: design direction

Status: **Proposed**. It is design expression only. The product items it builds on are **Approved** in `PRODUCT_VISION.md` (identity, adult curiosity and adventure, experience first, location-aware ambition as an ambition only). The current look is recorded in `DESIGN.md` as **Existing implementation**: the historical baseline, under reconsideration. No part of the new direction below is a requirement until the user approves it.

This document describes how Sidequest should look and behave visually. Exact tokens (colours, sizes, spacing) stay in `DESIGN.md` until a new system is approved. Screen detail is in `SCREEN_SPECIFICATIONS.md`.

## Status of this document

| Item | Status |
|---|---|
| Product identity, adult curiosity and adventure, experience first (see `PRODUCT_VISION.md`) | Approved |
| Visual expression of the feel (see `PRODUCT_VISION.md`) | Proposed |
| Discovery-first layout (a design expression of the approved "experience first" priority) | Proposed |
| Action hierarchy principle | Proposed |
| Signature Quest Reveal treatment | Proposed |
| Category visual treatments | Proposed |
| Current colour, type, spacing and motif tokens | Existing implementation (see `DESIGN.md`) |
| Lucide outline icon set | Approved (decision log, 2026-12-03); package approval pending in `PRODUCT.md` |

## Prototypes and production rules

This section is the single source for how proposed designs relate to the app. Other documents point here.

- **Prototypes may be created before visual approval.** Proposed concepts and isolated design prototypes live under `docs/design/` (or `design/`). They are separate from the Flutter app and are not imported by it. Their purpose is to give the user something concrete to review.
- **Prototypes may challenge existing constraints.** The Designer may challenge the current visual rules inside prototypes, including imagery, colours, typography, shapes, gradients and shadows.
- **Production rules stay in force.** The rules in `DESIGN.md` apply to the Flutter app until a replacement direction is selected: by the user, or by the software factory under the 2026-12-04 delegation in `CLAUDE.md`.
- **Selection before implementation.** A proposed design is built into the Flutter app only once it is selected (by the user, or by the factory under the delegation). Selection is logged in `DECISIONS.md`, and `DESIGN.md` is updated in the same pull request as the implementation. Reserved to the user regardless: golden baseline regeneration, production licensing choices, new dependencies, and genuine device checks. _Supersedes the earlier rule "No production implementation without approval", 2026-12-04._

## Direction

**Proposed.** Sidequest should feel like a premium, editorial lifestyle product: bold, warm and playful for adults. Its personality should come from confident type, intentional colour and strong visual moments, not from clutter or decoration.

## Discover

**Proposed:**

- Discovery first, not form first. The screen should invite the user to explore, not to fill in a form.
- Strong brand presence and a clear focal point.
- An immediate, low-friction way to get a quest.
- Time, budget and mood are available, but not overwhelming.
- Clear action hierarchy: one primary action.
- The Continue Quest card appears only when an active quest exists.
- The layout can later hold location-aware content, without building it now.

## Quest Reveal (signature screen)

**Proposed.** Quest Reveal is the signature moment. It should feel like receiving an invitation or a mission.

- A strong visual treatment: a photo, an illustration or a graphic composition.
- An expressive title.
- A clear mission text.
- Duration, budget and mood as supporting information only.
- Accept Quest is the primary action. Save and Skip are secondary.
- Intentional spacing, with no excessive empty space.
- Category-specific visual treatments, without hand-made art for each quest.

## Active Quest, Quest Completion, Saved, Quest Log

**Proposed.** These four screens set long-term direction only. They do not expand the MVP scope.

- **Active Quest:** the user is on an adventure, not working through a checklist. Prioritise the mission and the completion action.
- **Quest Completion:** rewarding and celebratory, with no extra gamification.
- **Saved:** a curated collection of future adventures, not a bookmark list.
- **Quest Log:** a personal collection of memories, not a task history.

## Visual principles

**Proposed:**

- Clear visual and action hierarchy. One primary action per screen.
- Intentional colour: lead each screen with one main colour accent.
- Expressive typography, with headlines that carry personality.
- Consistent spacing and components.
- Accessible contrast and touch targets (see `DESIGN.md` for the minimum sizes that apply now).
- Meaningful visual content: imagery and graphic compositions should say something about the quest.
- Mobile first. Production rules for the MVP are in `DESIGN.md`. The light-theme-only and no-emoji rules were in the removed `AGENTS.md` and are not yet restated in `DESIGN.md`; the user confirms them.

## Things to avoid

**Proposed:** generic stock imagery, and any feature that adds complexity without helping the user decide.

Gradients and shadows are production rules in `DESIGN.md`. Emojis and default Material styling were in the removed `AGENTS.md` and are not yet restated there. They apply to the Flutter app. Prototypes may explore them (see [Prototypes and production rules](#prototypes-and-production-rules)).

## Open questions for the user

1. Should the new direction replace the Urban Adventure look in `DESIGN.md`, or sit alongside it?
2. Is imagery allowed in the MVP? `DESIGN.md` says no imagery; Quest Reveal in this direction needs a visual treatment.
3. Which visual references should the designer use for the mockups in `docs/design/`?

Each change to this direction is recorded in `DECISIONS.md` once approved.
