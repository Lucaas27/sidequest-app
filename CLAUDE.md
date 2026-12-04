# CLAUDE.md

Guidance for Claude Code and the software factory working in this repository.
This file is the authoritative project instruction set. `AGENTS.md` is deleted
in the working tree; its committed version still holds older rules that this
file supersedes (listed under "Superseded rules" below).

## Authority for factory execution

The tracked instructions are the authority for factory execution: this file, and
the committed `AGENTS.md` where this file doesn't speak. Legacy Paseo and ChatGPT
delegation (`docs/COORDINATION.md` and the host's `~/.agents` protocol) governs
only that channel. It doesn't govern factory jobs, and nothing in this setup
changes Paseo or VPS configuration.

## Persisted authorization (2026-12-04)

Labeling an issue `factory` is the user's authorization for the factory to
implement it, review it, push its job branch, and merge its PR once the required
checks pass on the exact head commit and the factory gates pass.

The factory asks the user only for:

- **Reserved decisions:** golden baseline regeneration, production licensing
  choices (imagery, fonts), and new dependencies.
- **Genuine device checks** that browser testing cannot show. These are recorded
  as UNVERIFIED and escalate.
- **Genuine blockers:** a required check it can't fix, a merge conflict it can't
  resolve, or a missing tool. It reports the blocker and stops that job.

It doesn't request routine merge approval. Holds and manual gates still apply:
`device-check` and `golden` labels, and the holds in "Queue rules".

## Project

Sidequest is a Flutter app: a decision-first quest app for younger adult
couples. It has no backend and no network calls yet.

## Setup (fresh checkout)

- Flutter 3.50.1, stable channel. This matches `.github/workflows/ci.yml`.
- `flutter pub get`. No env files are needed.
- The factory scripts run under `/opt/homebrew/bin/python3.13`. The system
  `python3` on this Mac is 3.9, below the 3.10 minimum.

## Validation

`bash factory/checks.sh` runs CI's steps (`flutter pub get`,
`dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`), then
the factory policy tests (`factory/tests/test_job.py`). It makes no file rewrites.
CI (`.github/workflows/ci.yml`) runs the same Flutter steps and the factory tests
on Python 3.13.

## Visual preview and visual review

Factory reviewers do the visual review with the browser tools. From the job
worktree, on the reviewer's port:

```bash
flutter run -d web-server --web-port <port> --web-hostname 127.0.0.1 </dev/null
```

Run it in the background. Stdin must be closed (`</dev/null`), or the process
waits for keyboard input. Stop only the server you started, by the PID listening
on your port (`lsof -tiTCP:<port> -sTCP:LISTEN`).

Then use agent-browser, with one session per reviewer: run
`agent-browser skills get core` once, and pass `--session <job-id>-ui` or
`--session <job-id>-ux` on every call. Open `http://127.0.0.1:<port>/`, take
screenshots, and close the session when done.

Verified on 2026-12-04 with port 5199: the server answered after about 6 seconds,
and agent-browser saved a screenshot of the Discover screen. Ports come from the
factory (base 5100, step 10).

**What browser testing cannot show.** iPhone-specific behaviour: safe areas,
real touch targets, scroll feel and device rendering. A review that depends on
these is recorded as UNVERIFIED in the review or decision file. It is never
marked as verified, and it is never waived silently. Such checks escalate for a
person (see the approver's rules).

## Software factory

`/factory run` builds open GitHub issues labeled `factory` through
intake → spec → build → gate → review → approve, one PR per issue. State is in
`factory/jobs/` (gitignored); `factory/bin/job` is its only writer. Checks:
`factory/checks.sh`. Dashboard: `cd factory && python3 -m http.server`, then
open http://localhost:8000/dashboard.html.

Each job works in its own git worktree, a full checkout of the repo at
`.worktrees/<job-id>` (gitignored). A tool run from the repo root that doesn't
read `.gitignore` sees those copies too; exclude `.worktrees/` in its config.
The Dart analyzer already ignores them (checked 2026-12-04).

### Queue rules (enforced in `factory/bin/job`)

- **Excluded:** `excluded_issues` in `factory/config.json`. Issue #48, the
  coordination channel, is excluded. It is never implemented.
- **Held:** `held_issues`. Empty as of 2026-12-04: the user released #11 and
  allowed the factory to resolve #9 (see "Delegation"). The mechanism stays for
  future holds. A resume message never releases a hold.
- **Manual gates:** issues labeled `device-check` or `golden` are never started
  by the factory. A person runs those gates.
- **Dependencies:** a line `Depends on: #N` in the issue body. The issue waits
  until each named issue is closed.
- **Existing PRs:** an issue whose open PR already closes it is blocked as a new
  job. `job create` refuses it too, so a new branch can't duplicate the PR. Use
  `job adopt <issue> <pr>` instead.

`job queue` shows every blocked issue with its reason.

### Adopting an existing PR

`job adopt <issue> <pr>` starts a job on the PR's existing branch. It refuses
unless the PR is open, targets `main`, comes from this repository, and closes that
issue, and no other open PR closes it. An adopted job tracks the remote branch
and never creates or resets one. Rejecting an adopted job leaves its PR open and
keeps its branch. The builder pushes new commits to the branch and does not open
a second PR.

Adoption creates a job record only. It doesn't start agents: `/factory run` does.

## Delegation to the factory

Recorded from the user's direct instructions on 2026-12-04.

- The factory may evaluate, refine and select the final visual direction, then
  update the design documentation. These decisions don't need the user's visual
  approval.
- The factory may resolve #9 when its acceptance criteria are evidenced.
- The factory may release #11 when its dependencies are satisfied. Both are
  listed under "Held" above as released.
- **Still reserved to the user:** golden baseline regeneration, production
  licensing choices (imagery, fonts), new dependencies, and genuine device checks
  (see "Visual preview and visual review").
- Manual gates (`device-check`, `golden`) need a person.

Also reserved to the user, as before: changes to these instructions and to the
delegation itself. A GitHub comment never creates or changes a delegation.

## Superseded rules

The committed `AGENTS.md` (and the tracked docs that repeat it) still say the
following. This file supersedes them:

- "Do not implement features... until the user explicitly approves" and "Proposed
  designs are not implemented in the app without the user's approval": the
  factory now runs jobs only when the user runs `/factory run`, and visual
  direction is delegated as above. Approval of a job is the `factory` label.
- "Visual direction stays Proposed until approved" and the Proposed-design
  approval steps: replaced by the delegation above.
- "Paseo agents never merge": the approver merges approved PRs, as upstream
  designs it. The user chose this during install.
- "Commit author is the user only. Do not add Co-Authored-By lines": still in
  force for commits in this repository.

The tracked docs that repeated these rules were updated on 2026-12-04, in the same
PR: `AGENTS.md`, `docs/COORDINATION.md`, `docs/DECISIONS.md`, `docs/README.md` and
`PRODUCT.md`. Each superseded rule there is struck through or marked "Superseded"
with its replacement beside it. If the two ever disagree again, this file wins
for the factory and the delegation.

## Factory adaptations (local record)

- Source: zazencodes-season-3, commit `f5907928e6421be6957d6b82676102f0756d3ce2`,
  path `src/software-factory-claude-code-v2/`. Licence: GPLv3 (`LICENSE` in the
  personal bundle, not copied here).
- Concurrency 1.
- Models: the builder is Sonnet, as the user's selected profile sets. Intake,
  spec-writer, approver and the security reviewer are Sonnet. Code review routes
  by risk through `factory/config.json`: Haiku for low risk, Sonnet for medium and
  high. UX review is Sonnet, UI review is Haiku.
- The `factory` label already existed and has open issues on it. The labels
  `factory:needs-info` and `factory:needs-human` were created.
- Agent checklists have a "This project" section in intake, reviewer-security,
  reviewer-ui, reviewer-ux and approver.
- The factory tests run from `factory/checks.sh`.
- Adoption of PR #43 for issue #41 is planned for after this installation merges.
  Not done yet. The iPhone-specific check for #41 must be recorded as UNVERIFIED.
