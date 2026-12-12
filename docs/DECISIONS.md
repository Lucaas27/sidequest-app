# Design decisions

> **History.** This is still the design decision log for new decisions, but quest-era entries below (quests, Quest Reveal, prototypes under `docs/design/`) are kept as history. They are superseded by `DESIGN.md` and the Stitch design (`design/stitch.json`). Do not build from them.

This log records design decisions and their rationale. It holds design decisions only.

- Product decisions (identity, audience, long-term ambition, scope, data, architecture, storage, testing, mood vocabulary) are in the decision log in `PRODUCT.md`. The product vision text is in `PRODUCT_VISION.md`.
- Design decisions go here, labelled **Approved**, **Proposed** or **Existing implementation**.

Add new entries at the top. Once a proposal is approved, change its status and add the date of approval.

| Date | Status | Decision | Rationale |
|---|---|---|---|
| 2026-12-04 | Approved | Factory delegation: the software factory may evaluate, refine and select the final visual direction, then update `DESIGN.md`, `DESIGN_DIRECTION.md` and this log. Its selection doesn't need the user's visual approval. It may resolve #9 when its acceptance criteria are evidenced, and it has released #11 (its dependency #10 is closed). Still reserved to the user: golden baseline regeneration, production licensing choices (imagery, fonts), new dependencies, and genuine device checks that browser testing cannot show. | Given directly by the user on 2026-12-04. It replaces the earlier reservation of visual direction to the user and the holds on #9 and #11. The authoritative rules are in `CLAUDE.md`. Superseded rows below are kept as history and marked. |
| 2026-12-04 | Approved | Product and design docs live in the repo: `PRODUCT.md` and `DESIGN.md` keep their roles, and `docs/` holds the missing topics, indexed by `docs/README.md`. | One source of truth per topic, so agents and humans read the same facts. |
| 2026-12-04 | Approved | Isolated prototypes under `docs/design/` may be created before visual approval and may challenge existing visual constraints. Production rules in `DESIGN.md` stay in force for the Flutter app until a replacement is selected (by the user, or by the factory under the top-row delegation). ~~Proposed designs are not implemented in the app without approval.~~ _Superseded 2026-12-04: a design is implemented once the factory selects it under the delegation (top row). The prototype rule above still holds._ | Lets the user review concrete options (issue #41) without changing the shipped look. See `DESIGN_DIRECTION.md`. |
| 2026-12-04 | Approved | Agents read the relevant docs at the start of every session and must not deviate silently from approved decisions. Approved design changes update the docs. UI pull requests include mobile screenshots or visual verification where possible. | Keeps the approved direction visible in review and stops drift. |
| 2026-12-04 | Proposed | The new visual direction (premium, playful for adults, editorial, discovery-first, signature Quest Reveal) replaces the Urban Adventure look. | The current look is under reconsideration. Not yet selected; see `DESIGN_DIRECTION.md`. Selection is delegated to the factory (top row) and is not yet made. |
| 2026-12-04 | Existing implementation | The Urban Adventure look (colours, type, sharp and soft shapes, flat, no imagery) is the historical baseline in `DESIGN.md`. | Recorded as the current state while the direction is reviewed. |
| 2026-12-04 | Proposed | Quest Reveal gets a strong visual treatment (photo, illustration or graphic composition) with category-specific treatments rather than per-quest art. | Makes the signature moment memorable without hand-made art for each quest. Requires a decision on imagery (see `DESIGN_DIRECTION.md`). Imagery licensing stays with the user (top row). |
| 2026-12-04 | Proposed | Saved, Active Quest, Quest Completion and Quest Log describe long-term visual direction only. | Keeps future intent visible without expanding MVP scope. |
| 2026-12-03 | Approved | Icons: Lucide outline set. | Consistent outline style without Material defaults. Package approval is still pending (see `PRODUCT.md`). |
| 2026-12-04 | Approved | `shared_preferences` (via `SharedPreferencesAsync`) stores the Profile preferences, approved on #65. Nothing else is persisted yet. | Keeps the Location services and Weekend event alerts toggles across restarts, with no backend or accounts. |
| 2026-12-04 | Approved | Map provider: Google Maps via `google_maps_flutter`, approved on #66. The API key is read from `--dart-define=MAPS_API_KEY` and never committed. Without a key the app draws a fallback map (grid with price pins) so the web preview, tests and CI need no key or network. Activity coordinates are approximate neighbourhood centres, never addresses. | Matches the Stitch Map Explorer screen. Real Google tiles are unverified here; see `docs/MAPS_API_KEY.md`. |

Approved product vision decisions (2026-12-04) are recorded in the `PRODUCT.md` decision log, with the full text in `PRODUCT_VISION.md`. They are not repeated here.
