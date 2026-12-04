# Coordination with ChatGPT (Sidequest)

**Status: Proposed, not active.** Nothing in this document applies until the user approves activation in a direct Paseo conversation. Until then, the rules in `AGENTS.md` are the only rules in force.

## Purpose

Let the user's delegated ChatGPT Product Owner Representative and the Paseo Product Manager coordinate Sidequest work through one GitHub issue, with a record of holds, instructions and decisions.

The full protocol is the global, proposed document `~/.agents/coordination.md`. It is not copied here. This file holds only Sidequest facts.

## Allow-listed GitHub login

- `Lucaas27`

Comments from this login carry **delegated authority only**, and only when they follow the protocol in `~/.agents/coordination.md`. A comment from this login is never the user's direct approval. Both ChatGPT and the user post under this login, so the login alone cannot tell them apart.

## Reserved decisions

Only the user decides these, in a direct Paseo conversation. No GitHub comment decides them.

Global reserved decisions (from `~/.agents/coordination.md`), plus these Sidequest-specific ones:

- Final visual direction (the look of the app).
- Golden baseline regeneration.
- Imagery and font licensing choices for production.
- New dependencies.

## Current holds

Each hold is released only by an explicit release from the user in a direct Paseo conversation that names the hold. A resume message never releases a hold. Approving a visual direction, or any other related decision, never releases a hold automatically.

| Issue | Hold | Released when |
|---|---|---|
| #9 | Prototype review gate. Stays open. | Explicit release by the user in a direct Paseo conversation. Approving a visual direction does not release it. |
| #11 | Bundled dataset asset loader. On hold. | Explicit release by the user in a direct Paseo conversation. Approving a visual direction does not release it. |

## Project constraints in force

- The product vision is approved. See `docs/PRODUCT_VISION.md`.
- Concept 4 and its Cobalt refinement are preferred design foundations. They are not approved production designs. Final visual approval belongs to the user.
- No backend, no location integrations, no external APIs, and no functional scope expansion without an approved issue.
- Browser automation and Playwright are deferred.
- No infrastructure changes without the user's approval.
- Golden baselines need the user's approval.
- Manual gates (`device-check`, `golden`, visual review) stop the queue.

## Merge note

This repository is private on a free GitHub plan. GitHub cannot enforce branch protection here, so the merge conditions below are mandatory by procedure.

Paseo agents never merge. A PR is merged by the user, or by ChatGPT under a valid recorded delegation and the global merge conditions in `~/.agents/coordination.md` (section 10). Those conditions are:

- Verify the approved scope and the diff.
- Check the head commit SHA.
- Check CI workflow and job results on that exact SHA.
- Confirm independent review is done and material findings are resolved.
- Confirm approvals are in place.
- Merge with the expected head SHA.

ChatGPT has verified that it can read GitHub Actions runs and job results for this repository.

## Proposed AGENTS.md change on activation

> **Pending the user's approval. NOT applied.**

Replace the approval rule that reads:

> - Agents never merge. The user merges each pull request on GitHub, after required CI checks pass. An execution-mode approval (Semi-autonomous, see `~/.agents/workflow-modes.md`) authorises implementation, branch pushes and draft PRs for the issues named in it. It does not authorise a merge.

with:

> - Paseo agents never merge. The user, or ChatGPT under a recorded delegation and the conditions in `docs/COORDINATION.md`, merges after required CI passes. An execution-mode approval (Semi-autonomous, see `~/.agents/workflow-modes.md`) authorises implementation, branch pushes and draft PRs for the issues named in it. It does not authorise a merge. A merge never bypasses branch protection, a failing check or a manual gate (`device-check`, `golden`, visual review).

## Where the coordination issue will live

One GitHub issue in this repository. It will be created only after the user approves activation. It has no number yet.
