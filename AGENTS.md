# AGENTS.md

Guidance for AI agents and contributors working on Sidequest. Before changing anything user-facing, read the reading list for your role in the "Documentation rules" section below. The documentation index is `docs/README.md`.

**Authority for the software factory.** `CLAUDE.md` is authoritative for the factory and for the 2026-12-04 delegation of visual decisions to it. Where this file differs on those points, `CLAUDE.md` wins. The delegation is logged in `docs/DECISIONS.md`.

## Project

- Sidequest: a Flutter mobile app. Decision-first quests, not an activity directory.
- Primary user: younger couples. Test market: Manchester (the app is not restricted to one city).
- The developer is a .NET developer learning Flutter. Explain Flutter concepts briefly when they matter, and map them to .NET equivalents where helpful.

## Approval rules

- Do not implement features, create issues or create branches until the user explicitly approves, or until ChatGPT authorises it under a recorded delegation covering this repository and scope.
- Discussing an idea is not approval to build it.
- The software factory runs only when the user runs `/factory run`. A factory job is approved by its `factory` label (see `CLAUDE.md`).
- Reserved to the user, even under the factory delegation (2026-12-04): golden baseline regeneration, production licensing choices (imagery, fonts), new dependencies, and genuine device checks that browser testing cannot show.
- Paseo agents never merge. The user, or ChatGPT under a recorded delegation and the conditions in `docs/COORDINATION.md`, merges after required CI passes. An execution-mode approval (Semi-autonomous, see `~/.agents/workflow-modes.md`) authorises implementation, branch pushes and draft PRs for the issues named in it. It does not authorise a merge. A merge never bypasses branch protection, a failing check or a manual gate (`device-check`, `golden`). Exception, decided by the user on 2026-12-04: the software factory's approver merges the PRs it approves, under `CLAUDE.md`. Visual review is no longer a manual gate; the factory performs it.
- Close an issue only after its pull request is verified merged (`gh pr view <n> --json state,mergedAt` shows `MERGED`). Never close an issue for an open or unmerged PR.
- Approval ends when its repository, issue scope, mode or expiry no longer matches. A pause or revoke instruction from the user overrides any approval immediately.
- Deployments and external publishing need explicit approval.
- Never grant or assume sudo. Never store or print credentials.
- Coordination with ChatGPT is approved for activation (2026-12-04). It takes effect only when the global protocol is installed and verified and the local delegation record exists on the host; see `docs/COORDINATION.md`.

## Architecture

- Feature-first folders under `lib/features/<feature>/` with presentation, state and domain layers.
- Riverpod for state and dependency injection. Override providers in tests.
- Repositories sit behind interfaces. Implementations use `shared_preferences` (`SharedPreferencesAsync` where appropriate). Do not add other storage packages.
- Avoid new packages unless the issue requires them. Say why in the PR.
- **Material imports (decided, approved by the user):** import Material widgets, theme and colour APIs from `package:material_ui/material_ui.dart`. Never import `package:flutter/material.dart`: it is deprecated on the pinned Flutter 3.50.1 SDK and `flutter analyze` fails on it. `material_ui` is the official standalone Material package, following Flutter's Material and Cupertino decoupling. Cupertino widgets, if ever needed, come from `package:cupertino_ui`. Do not downgrade Flutter to avoid this without the user's approval.
- Domain logic (filtering, selection, skip rules) is pure Dart with no Flutter imports.
- Navigation: `NavigationBar` with `IndexedStack` for the three tabs. Push Quest Reveal and Active Quest on top.
- Quest data: a bundled JSON asset, loaded once at startup and validated against the schema in `PRODUCT.md`.

## Coding standards

- Keep changes small and independently testable.
- Format with `dart format`. Analyse with `flutter analyze` with no warnings.
- Name files in `snake_case`, classes in `UpperCamelCase`, and private members with a leading underscore.
- Put no magic values in widgets. Colours, spacing and text styles come from `lib/core/theme/`.
- Write unit tests for pure logic and widget tests for screens. Mirror the `lib/` structure under `test/`.
- Persistence is verified with integration tests on real device or emulator storage: write, restart the app or store, and read back. Mocked `shared_preferences` is acceptable only for pure serialisation logic.
- Golden tests compare against approved baselines only. Regenerating a baseline needs the user's approval in the PR.
- Maps and native persistence behaviour must be verified on a real device before their issues close.
- Do not add a dependency without stating why in the pull request.

## Design rules (production Flutter app)

These rules apply to the Flutter app. Proposed prototypes under `docs/design/` are not bound by them, and may challenge them (see "Prototypes and production rules" in `docs/DESIGN_DIRECTION.md`). The rules stay in force until a replacement is selected: by the user, or by the software factory under the 2026-12-04 delegation in `CLAUDE.md`.

- Follow `DESIGN.md` exactly. Use Space Grotesk for headlines and Inter for body and UI text.
- Use only the tokens in `DESIGN.md`. Do not introduce new colours.
- Tangerine is never text on off-white. Never place white text on tangerine.
- No gradients, no shadows, no emojis in the UI, no default Material styling.
- No imagery in the MVP.
- Sharp corners for cards and editorial blocks; rounded controls.
- Maximum one sticker and one arrow per screen.
- Light theme only in the MVP.
- A visual direction is implemented in the app only once it is selected: by the user, or by the software factory under the 2026-12-04 delegation. Selection updates `DESIGN.md`, `docs/DECISIONS.md` and this section in the same pull request.

## Documentation rules

- **Mandatory reading at the start of every session.** Establish context from the repository, not from earlier chat history.
  - Product agents: `PRODUCT.md`, `docs/PRODUCT_VISION.md`.
  - Designers: `docs/PRODUCT_VISION.md`, `docs/DESIGN_DIRECTION.md`, `docs/SCREEN_SPECIFICATIONS.md`, `DESIGN.md`.
  - Developers, before any UI work: `DESIGN.md` and `docs/SCREEN_SPECIFICATIONS.md` for the screen touched.
  - Reviewers: check UI changes against the approved direction in `docs/DESIGN_DIRECTION.md` and the screen specs.
- **Status labels.** Every design item is **Approved**, **Proposed** or **Existing implementation** (see `docs/README.md`). Do not write a Proposed item as a requirement.
- **Approved product vision (2026-12-04):** a premium, playful discovery app for adults; experience first, configuration second; location-aware quest recommendations as a long-term ambition. The ambition is not approval to implement it or to commit to any backend architecture. Each such feature needs its own approved issue. Visual direction stays Proposed until it is selected: by the user, or by the factory under the delegation in `CLAUDE.md`.
- **No silent deviation.** Do not deviate from an approved decision without the user's approval. Raise the conflict in the issue or PR.
- **Approved design changes update the docs.** Update the relevant document (`PRODUCT.md`, `DESIGN.md`, `docs/`) and log the decision in `PRODUCT.md` (product) or `docs/DECISIONS.md` (design) in the same PR.
- **One source of truth per topic.** Use the index in `docs/README.md`. Do not duplicate content across documents.
- **Visual evidence.** UI pull requests include mobile screenshots or other visual verification where possible.

## Content rules

- Quests never name a specific venue, business or address.
- Explore quests describe a type of place and provide a `mapsQuery` for a "near me" Maps search.
- Anywhere quests must be safe to do alone or together, and must not require location.
- Mood tags come only from the fixed vocabulary in `PRODUCT.md`.

## Testing and verification

- Run `dart format --set-exit-if-changed .`, `flutter analyze` and `flutter test` before reporting success.
- Report failing output faithfully. Do not claim success without evidence.
- Flutter builds and tests run in GitHub Actions on x64 runners. The VPS is aarch64 with no official Flutter SDK. Do not install unofficial Flutter SDKs or change VPS infrastructure.
- To check CI, run `gh pr checks <n>` first. If it fails with "Resource not accessible by personal access token", the token lacks checks-read access. Do not treat that as missing CI. Verify instead with `gh run list --branch <branch>` and `gh run view <run-id> --json headSha,conclusion,jobs`, and confirm that `headSha` equals the latest commit (`git rev-parse HEAD`).
- Web previews are built on demand (manual workflow trigger), not on every push, to conserve CI usage.
- A preview is temporary. It is started and stopped on request from Paseo (a configured workspace script), serves only from the VPS Tailscale address, and leaves no persistent service. Never bind a preview to a public interface.
- Factory visual review uses the local Flutter web preview and agent-browser, as `CLAUDE.md` sets out. iPhone-specific checks are not covered by it and stay manual: record them as UNVERIFIED, never as verified.
- Issues list their dependencies explicitly. Do not start an issue whose dependencies are open.

## Git

- Work on feature branches named `feature/issue-<number>-<slug>`, each in its own Git worktree. Factory jobs use `factory/<job-id>` branches; an adopted PR keeps its existing branch. Keep commit messages short and in the imperative mood.
- Never push to `main` directly, never force push, and never delete a remote branch. Exception (2026-12-04): the software factory deletes its own `factory/<job-id>` branch after that job's PR merges or is rejected. It never deletes the branch of an adopted PR.
- Commit author is the user only. Do not add `Co-Authored-By` lines.
- Do not rewrite published history without asking.
