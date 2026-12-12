> **History.** This index describes quest-era prototype work. It is kept as history and is superseded by `DESIGN.md` and the Stitch design (`design/stitch.json`). The prototype files were removed on 2026-12-04. Do not build from it.

# Design prototypes and mockups

The comparison page and prototypes were removed on 2026-12-04.

Prototypes and mockups may be created before visual approval. Their purpose is to give the user something concrete to review. They are Proposed, and they are separate from the Flutter app. The app does not import them.

The Designer may challenge existing visual constraints here, including imagery, colours, typography, shapes, gradients and shadows. The production rules in `DESIGN.md` still apply to the app until a replacement direction is selected (by the user, or by the factory under the delegation in `CLAUDE.md`). The full rules are in [Prototypes and production rules](../DESIGN_DIRECTION.md#prototypes-and-production-rules).

When files are added here:

- Name each file after its screen, for example `discover-v1.png` or `quest-reveal-v1.html`.
- Mark each file as **Proposed** in the index below until the user approves it. Record approval in `../DECISIONS.md`.
- Link each mockup from `../SCREEN_SPECIFICATIONS.md`.
- Keep this README as the index of files and their status.

## Index

| File | Screen | Status |
|---|---|---|
| Prototype HTML, brand marks and screenshot checklists | Removed on 2026-12-04 | Removed |
| [Exploration notes](EXPLORATION.md) | Design rationale, assets and recommendation | **Proposed** |

## Cobalt v2 in Flutter (issue #54)

Discover and Quest Reveal now use the Cobalt v2 look in light mode: a cobalt hero with an orange "Surprise me" action, soft tinted Mood tiles, featured cards on peach and periwinkle surfaces, and a cobalt reveal panel with an orange chip and Accept. Colours are named tokens in `lib/core/theme/app_colors.dart`. Imagery is colour blocks with Lucide icons; no photographs or prototype marks are used. The two golden tests will fail against the new look until the user regenerates the baselines.
