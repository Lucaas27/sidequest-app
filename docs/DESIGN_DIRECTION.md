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
- Mobile first. Light theme only in the MVP.

## Things to avoid

**Proposed:** gradients, shadows, emojis in the UI, default Material styling, generic stock imagery, and any feature that adds complexity without helping the user decide.

Note: `AGENTS.md` and `DESIGN.md` currently forbid gradients and shadows. Those rules stay in force until the user approves a change.

## Open questions for the user

1. Should the new direction replace the Urban Adventure look in `DESIGN.md`, or sit alongside it?
2. Is imagery allowed in the MVP? `DESIGN.md` says no imagery; Quest Reveal in this direction needs a visual treatment.
3. Which visual references should the designer use for the mockups in `docs/design/`?

Each change to this direction is recorded in `DECISIONS.md` once approved.
