# Design prototypes and mockups

Review the three proposed directions in the comparison page.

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
| [Compare the concepts](../../design/prototypes/index.html) | All six screens | **Proposed** |
| [Editorial lifestyle](../../design/prototypes/concept-1-editorial/index.html) | Interactive Discover and Quest Reveal | **Proposed** |
| [Urban adventure](../../design/prototypes/concept-2-urban/index.html) | Interactive Discover and Quest Reveal | **Proposed** |
| [Modern discovery](../../design/prototypes/concept-3-discovery/index.html) | Interactive Discover and Quest Reveal | **Proposed** |
| [Contemporary Adventure v1](../../design/prototypes/concept-4-contemporary/index.html) | Interactive Discover and Quest Reveal with extension previews | **Proposed** |
| [Contemporary Adventure visual refinement](../../design/prototypes/concept-4-refined/index.html) | Three art directions with the same interaction model | **Proposed** |
| [Detour mark](../../design/prototypes/concept-4-refined/assets/detour.svg) and [Open Door mark](../../design/prototypes/concept-4-refined/assets/door.svg) | Brand symbols | **Proposed** |
| [Cobalt & orange v2](../../design/prototypes/concept-4-cobalt-v2/index.html) | Focused refinement of B with two brand marks | **Proposed** |
| [Prototype guide](../../design/prototypes/README.md) | Opening and testing | **Proposed** |
| [Screenshot checklist](../../design/prototypes/screenshots/README.md) | iPhone visual review | **Proposed** |
| [Exploration notes](EXPLORATION.md) | Design rationale, assets and recommendation | **Proposed** |

## Cobalt v2 in Flutter (issue #54)

Discover and Quest Reveal now use the Cobalt v2 look in light mode: a cobalt hero with an orange "Surprise me" action, soft tinted Mood tiles, featured cards on peach and periwinkle surfaces, and a cobalt reveal panel with an orange chip and Accept. Colours are named tokens in `lib/core/theme/app_colors.dart`. Imagery is colour blocks with Lucide icons; no photographs or prototype marks are used. The two golden tests will fail against the new look until the user regenerates the baselines.
