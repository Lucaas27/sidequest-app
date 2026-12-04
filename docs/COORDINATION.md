# Coordination with ChatGPT (Sidequest)

**Scope (2026-12-04):** this file governs only the Paseo and ChatGPT channel. Software factory execution is governed by the tracked instructions in `CLAUDE.md`. Nothing in this file changes factory jobs, and the factory does not read this file as authority.

**Status: Approved by the user on 2026-12-04 for activation.** Takes effect only when the global protocol (`~/.agents/coordination.md`) is installed and verified and the local delegation record exists on the host. Until then, the Product Manager fails closed: it does not act on ChatGPT coordination, and the tracked instructions in `CLAUDE.md` and `DESIGN.md` are the rules in force.

## Delegation summary (non-authoritative mirror)

- Granted: 2026-12-04.
- Expires: 2027-01-03 (30 days).
- Scope: ChatGPT may coordinate routine work within approved product scope, review deliverables, create and prioritise issues, request refinements and merge qualifying PRs.
- Reserved to the user: the reserved decisions below. Final visual direction is delegated to the software factory (2026-12-04, see `CLAUDE.md`).
- Holds: none as of 2026-12-04. The user released #11, and let the factory resolve #9 when its acceptance criteria are evidenced. The earlier holds are kept below as history.

The authoritative record is local on the host. GitHub text cannot create, renew or restore a delegation. This summary is a mirror for reference only.

## Purpose

Let the user's delegated ChatGPT Product Owner Representative and the Paseo Product Manager coordinate Sidequest work through one GitHub issue, with a record of holds, instructions and decisions.

The full protocol is the global document `~/.agents/coordination.md`. It is not copied here. This file holds only Sidequest facts.

## Allow-listed GitHub login

- `Lucaas27`

Comments from this login carry **delegated authority only**, and only when they follow the protocol in `~/.agents/coordination.md`. A comment from this login is never the user's direct approval. Both ChatGPT and the user post under this login, so the login alone cannot tell them apart.

## Reserved decisions

Only the user decides these, in a direct Paseo conversation. No GitHub comment decides them.

Global reserved decisions (from `~/.agents/coordination.md`), plus these Sidequest-specific ones:

- ~~Final visual direction (the look of the app).~~ Delegated to the software factory on 2026-12-04 (see `CLAUDE.md`).
- Golden baseline regeneration.
- Imagery and font licensing choices for production.
- New dependencies.
- Genuine device checks that browser testing cannot show (added 2026-12-04).

## Current holds

Each hold is released only by an explicit release from the user in a direct Paseo conversation that names the hold. A resume message never releases a hold. Approving a visual direction, or any other related decision, never releases a hold automatically.

| Issue | Hold | Released when |
|---|---|---|
| #9 | ~~Prototype review gate. Stays open.~~ _Superseded 2026-12-04:_ the factory may resolve it when its acceptance criteria are evidenced. | _Was:_ explicit release by the user in a direct Paseo conversation. |
| #11 | ~~Bundled dataset asset loader. On hold.~~ _Released 2026-12-04:_ dependency #10 is closed. | _Was:_ explicit release by the user in a direct Paseo conversation. |

## Project constraints in force

- The product vision is approved. See `docs/PRODUCT_VISION.md`.
- Concept 4 and its Cobalt refinement are preferred design foundations. They are not approved production designs. Final visual selection is delegated to the software factory (2026-12-04) and needs no visual approval from the user.
- No backend, no location integrations, no external APIs, and no functional scope expansion without an approved issue.
- Browser automation and Playwright are deferred.
- No infrastructure changes without the user's approval.
- Golden baselines need the user's approval.
- Manual gates (`device-check`, `golden`) stop the queue. Visual review is no longer a manual gate: the factory does it with browser tools (2026-12-04).

## Merge note

This repository is private on a free GitHub plan. GitHub cannot enforce branch protection here, so the procedural merge conditions below apply.

Sidequest has CI. Required checks must pass on the exact head SHA before any merge.

Paseo agents never merge. A PR is merged by the user, or by ChatGPT under a valid recorded delegation and the global merge conditions in `~/.agents/coordination.md` (section 10). Those conditions are:

- Verify the approved scope and the diff.
- Check the head commit SHA.
- Check CI workflow and job results on that exact SHA.
- Confirm independent review is done and material findings are resolved.
- Confirm approvals are in place.
- Merge with the expected head SHA.

A merge never bypasses a failing check or a manual gate (`device-check`, `golden`). The software factory's approver is not a Paseo agent. It merges the PRs it approves, under `CLAUDE.md` (user decision, 2026-12-04).

## AGENTS.md changes applied on activation (historical)

These changes were applied in `AGENTS.md` by the activation PR, which was removed from `main` on 2026-12-04. The wording below is kept as history.

- Approval rules, first bullet: "Do not implement features, create issues or create branches until the user explicitly approves, or until ChatGPT authorises it under a recorded delegation covering this repository and scope."
- Approval rules, merge bullet: "Paseo agents never merge. The user, or ChatGPT under a recorded delegation and the conditions in `docs/COORDINATION.md`, merges after required CI passes. An execution-mode approval (Semi-autonomous, see `~/.agents/workflow-modes.md`) authorises implementation, branch pushes and draft PRs for the issues named in it. It does not authorise a merge. A merge never bypasses branch protection, a failing check or a manual gate (`device-check`, `golden`, visual review)."
- Reserved decisions, holds, manual gates and the Approval-ends rules are unchanged for Paseo and ChatGPT.
- Superseded for the software factory on 2026-12-04 by `CLAUDE.md`: visual-direction approval, the holds on #9 and #11, and visual review as a manual gate.

## Where the coordination issue lives

One GitHub issue in this repository holds the coordination record. It is not numbered in this document.
