# AGENTS.md

Guidance for AI agents and contributors working on Sidequest. Read `PRODUCT.md` and `DESIGN.md` before changing anything user-facing.

## Project

- Sidequest: a Flutter mobile app. Decision-first quests, not an activity directory.
- Primary user: younger couples. Test market: Manchester (the app is not restricted to one city).
- The developer is a .NET developer learning Flutter. Explain Flutter concepts briefly when they matter, and map them to .NET equivalents where helpful.

## Approval rules

- Do not implement features, create issues or create branches until the user explicitly approves.
- Discussing an idea is not approval to build it.
- Merges, deployments and external publishing need explicit approval.
- Never grant or assume sudo. Never store or print credentials.

## Architecture

- Feature-first folders under `lib/features/<feature>/` with presentation, state and domain layers.
- Riverpod for state and dependency injection. Override providers in tests.
- Repositories sit behind interfaces. Implementations use `shared_preferences`.
- Domain logic (filtering, selection, skip rules) is pure Dart with no Flutter imports.
- Navigation: `NavigationBar` with `IndexedStack` for the three tabs. Push Quest Reveal and Active Quest on top.
- Quest data: a bundled JSON asset, loaded once at startup and validated against the schema in `PRODUCT.md`.

## Coding standards

- Keep changes small and independently testable.
- Format with `dart format`. Analyse with `flutter analyze` with no warnings.
- Name files in `snake_case`, classes in `UpperCamelCase`, and private members with a leading underscore.
- Put no magic values in widgets. Colours, spacing and text styles come from `lib/core/theme/`.
- Write unit tests for pure logic and widget tests for screens. Mirror the `lib/` structure under `test/`.
- Persistence tests must use real storage behaviour: write, read back, and restart the store against the same backing file. Do not test persistence with only in-memory fakes.
- Do not add a dependency without stating why in the pull request.

## Design rules

- Follow `DESIGN.md` exactly. Use Space Grotesk for headlines and Inter for body and UI text.
- Use only the tokens in `DESIGN.md`. Do not introduce new colours.
- Tangerine is never text on off-white. Never place white text on tangerine.
- No gradients, no shadows, no emojis in the UI, no default Material styling.
- Sharp corners for cards and editorial blocks; rounded controls.
- Maximum one sticker and one arrow per screen.
- Light theme only in the MVP.

## Content rules

- Quests never name a specific venue, business or address.
- Explore quests describe a type of place and provide a `mapsQuery` for a "near me" Maps search.
- Anywhere quests must be safe to do alone or together, and must not require location.
- Mood tags come only from the fixed vocabulary in `PRODUCT.md`.

## Testing and verification

- Run `dart format --set-exit-if-changed .`, `flutter analyze` and `flutter test` before reporting success.
- Report failing output faithfully. Do not claim success without evidence.
- Preview builds are produced by CI (x64 runners). The VPS is aarch64 and has no official Flutter SDK; do not assume local Flutter tooling exists there.

## Git

- Work on feature branches. Keep commit messages short and in the imperative mood.
- Commit author is the user only. Do not add `Co-Authored-By` lines.
- Do not rewrite published history without asking.
