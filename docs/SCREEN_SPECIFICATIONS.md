> **History.** This document is kept as history. It describes the superseded quest concept (see `PRODUCT.md`), and it is superseded by `DESIGN.md` and the Stitch design (`design/stitch.json`). Do not build from it. Its screen names and Quest flows no longer match the app.

# Sidequest: screen specifications

Each screen has two parts:

- **MVP behaviour:** what the app does now. Source: `PRODUCT.md`, **Approved**.
- **Direction:** how the screen should feel and what it prioritises. Source: `DESIGN_DIRECTION.md`, **Proposed**.

Do not build direction items as requirements until they are selected: by the user, or by the software factory under the 2026-12-04 delegation (`CLAUDE.md`). Record the selection in `DECISIONS.md`.

Screen names follow the inventory in `PRODUCT.md`. The Quest Completion screen is called "Completion" there.

## 1. Discover

- **MVP behaviour (Approved):** Time, budget and mood filters. "Find a quest" and "Surprise me". Continue Quest card when a quest is active. It is the launch screen. Edge case: no matches shows an explanation and one-tap relaxed filters.
- **Direction (Proposed):** Discovery first, not form first. Strong focal point and brand presence. The fastest route to a quest is the most prominent action. Filters are present but not overwhelming. Layout can later hold location-aware content, without building it.

## 2. Quest Reveal

- **MVP behaviour (Approved):** Full quest card with Accept, Save and Skip. Accepting while another quest is active asks before replacing it.
- **Direction (Proposed):** The signature screen. It should feel like receiving an invitation or mission. It needs a strong visual (photo, illustration or graphic composition) and an expressive title, with a clear mission text. Duration, budget and mood are supporting information. Accept Quest is primary; Save and Skip are secondary. Category-specific treatments, not hand-made art for each quest.

## 3. Saved

- **MVP behaviour (Approved):** Bookmarked quests, each with Start and Remove.
- **Direction (Proposed):** A curated collection of future adventures, not a bookmark list. Long-term direction only. No scope expansion.

## 4. Active Quest

- **MVP behaviour (Approved):** Quest details, Open in Maps, Complete and Abandon. Only one active quest at a time. Abandon asks for confirmation and is never written to the log.
- **Direction (Proposed):** The user is on an adventure, not working through a checklist. Prioritise the mission and the completion action. Long-term direction only.

## 5. Quest Completion

- **MVP behaviour (Approved):** A single tap to complete. A stamp animation, then back to the Quest Log. No photos or proof.
- **Direction (Proposed):** Rewarding and celebratory, with no extra gamification (no streaks, badges or points). Long-term direction only.

## 6. Quest Log

- **MVP behaviour (Approved):** Completed quests with completion dates, grouped by month, stored locally.
- **Direction (Proposed):** A personal collection of memories, not a task history. Long-term direction only.

## Shared rules

- **Approved:** one primary action per screen; the navigation has three tabs (Discover, Saved, Quest Log).
- **Proposed:** one primary action per screen is applied strictly. Secondary actions are visually quieter.
- **Existing implementation:** components and tokens are in `DESIGN.md`.

## Proposed visual prototypes

The prototype comparison page was removed on 2026-12-04.

## Changing a screen

Any approved change to a screen updates this file and, where relevant, `PRODUCT.md`. Record the reason in `DECISIONS.md`.
