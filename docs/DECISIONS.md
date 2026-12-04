# Design decisions

This log records design decisions and their rationale. Product decisions (scope, data, architecture, storage, testing, mood vocabulary) are in the decision log in `PRODUCT.md`. Do not copy them here.

Each entry has a status:

- **Approved**: decided by the user.
- **Proposed**: under consideration. Not a requirement.
- **Existing implementation**: current state, recorded as a baseline.

Add new entries at the top. Once a proposal is approved, change its status and add the date of approval.

| Date | Status | Decision | Rationale |
|---|---|---|---|
| 2026-12-04 | Approved | Product and design docs live in the repo: `PRODUCT.md` and `DESIGN.md` keep their roles, and `docs/` holds the missing topics, indexed by `docs/README.md`. | One source of truth per topic, so agents and humans read the same facts. |
| 2026-12-04 | Approved | Agents read the relevant docs at the start of every session and must not deviate silently from approved decisions. Approved design changes update the docs. UI pull requests include mobile screenshots or visual verification where possible. | Keeps the approved direction visible in review and stops drift. |
| 2026-12-04 | Proposed | Sidequest is a premium, playful lifestyle and experience discovery app. Long-term it offers contextual experiences based on the user's surroundings. | Sets direction for the brand and future features. Current scope unchanged. |
| 2026-12-04 | Proposed | The new visual direction (premium, playful for adults, editorial, discovery-first, signature Quest Reveal) replaces the Urban Adventure look. | The current look is under reconsideration. Not approved; see `DESIGN_DIRECTION.md`. |
| 2026-12-04 | Existing implementation | The Urban Adventure look (colours, type, sharp and soft shapes, flat, no imagery) is the historical baseline in `DESIGN.md`. | Recorded as the current state while the direction is reviewed. |
| 2026-12-04 | Proposed | Quest Reveal gets a strong visual treatment (photo, illustration or graphic composition) with category-specific treatments rather than per-quest art. | Makes the signature moment memorable without hand-made art for each quest. Requires a decision on imagery (see `DESIGN_DIRECTION.md`). |
| 2026-12-04 | Proposed | Saved, Active Quest, Quest Completion and Quest Log describe long-term direction only. | Keeps future intent visible without expanding MVP scope. |
| 2026-12-03 | Approved | Icons: Lucide outline set. | Consistent outline style without Material defaults. Package approval is still pending (see `PRODUCT.md`). |
