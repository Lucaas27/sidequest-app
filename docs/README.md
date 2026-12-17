# Sidequest documentation index

Start here. Each topic has one source of truth. If two documents seem to disagree, the source of truth below wins, and the other document should be corrected.

## Status labels

Every design item in these documents carries one of these labels:

- **Approved**: the user has decided it. It is a requirement.
- **Proposed**: a direction or idea waiting for the user's decision. Do not build it as a requirement.
- **Existing implementation**: what the app or `DESIGN.md` currently does. It is a historical baseline, and it may be changed once a direction is selected: by the user, or by the software factory under the 2026-12-04 delegation in `CLAUDE.md`.

Nothing marked Proposed may be written into code, tests or screens as a requirement.

## Topics and sources of truth

| Topic | Source of truth | Status |
|---|---|---|
| What is built, what is pending, and the issue for each | [`docs/STATUS.md`](STATUS.md) | Current as of 2026-12-17. Update it in the PR that changes a status |
| How fast the web preview loads, how it is measured, what still slows it, and the phone-size screenshot check | [`docs/WEB_STARTUP.md`](WEB_STARTUP.md) | Measured 2026-12-15 |
| Product purpose, users, MVP scope, edge cases, product decision log | [`PRODUCT.md`](../PRODUCT.md) | Approved (MVP scope and decision log) |
| Product vision (identity, audience, long-term ambition) | [`docs/PRODUCT_VISION.md`](PRODUCT_VISION.md) | Approved identity and current activity discovery scope; additional location-aware recommendations remain an ambition. |
| Design system: tokens, type, spacing, components, screens (Stitch) | [`DESIGN.md`](../DESIGN.md) with `design/stitch/` and `design/stitch.json` | Approved (2026-12-04). Stitch project `14598455322806612663` |
| Design direction, per-screen specs, earlier decisions | [`docs/DESIGN_DIRECTION.md`](DESIGN_DIRECTION.md), [`docs/SCREEN_SPECIFICATIONS.md`](SCREEN_SPECIFICATIONS.md), [`docs/DECISIONS.md`](DECISIONS.md) | Superseded by the Stitch design (2026-12-04). Kept as history |
| Prototypes and mockups | none | Removed 2026-12-04. Stitch is the design tool |
| Stitch design workflow (new UI, redesigns, design approval) | [`CLAUDE.md`](../CLAUDE.md) "Design capability (Stitch)" and the personal `stitch-design` skill | Approved (2026-12-04). Stitch projects and approved screens are recorded in `design/stitch.json` |
| Agent rules: checks, proof of visual changes, reserved decisions, commits | [`CLAUDE.md`](../CLAUDE.md) | Approved. Working tips for agents are in [`.factory/notes.md`](../.factory/notes.md) |
| Known engine log messages (cause, verdict, re-check steps) | [`docs/ENGINE_LOGS.md`](ENGINE_LOGS.md) | Investigated 2026-12-07 (issue #79) |
| What the software factory may decide (the 2026-12-04 delegation) | [`CLAUDE.md`](../CLAUDE.md) "Design capability (Stitch)" and "Reserved for the owner" | Approved (2026-12-04). Authoritative for the software factory |
| Secrets: where they live, rotation, secret scanning and the pre-commit hook | [`docs/SECRETS.md`](SECRETS.md) | Approved (#106, #114). Enable the hook with `git config core.hooksPath scripts/hooks` |
| Safe Cloudflare and Supabase MCP setup for Claude Code and Codex | [`docs/CLOUD_MCP.md`](CLOUD_MCP.md) | Read-only development connections and approval boundaries (#169) |
| Owner launch checklist: the single ordered list of steps only the owner can do, linking to the detailed guides | [`docs/setup/OWNER_LAUNCH.md`](setup/OWNER_LAUNCH.md) | Written 2026-12-17. Add new owner-only steps here |
| Tester guide: how testers install, what to try, known rough edges, how to send feedback | [`docs/TESTER_GUIDE.md`](TESTER_GUIDE.md) | Written 2026-12-17. Keep its rough-edges list in line with `STATUS.md` |
| Supabase development project setup (owner guide: project, anonymous sign-in, signing keys, JWKS check) | [`docs/setup/SUPABASE.md`](setup/SUPABASE.md) | Guide written, waiting for the owner (#170) |
| Activity provider accounts (Viator, Ticketmaster, Skiddle, Geoapify) and staging Worker secrets | [`docs/setup/PROVIDERS.md`](setup/PROVIDERS.md) | Owner guide (#171). Placeholders only; checks print a status or count, never a key |
| Private web preview on every push to `main` (one-time owner steps, opening it on a phone, the checks each run makes, reading the run summary). Staging only | [`docs/setup/WEB_PREVIEW.md`](setup/WEB_PREVIEW.md) | Owner guide. Custom Domain and Access set up and checked 2026-12-15 |
| Public privacy page: how to put `site/privacy/index.html` online at an address you choose, check it, and update it | [`docs/setup/PRIVACY_PAGE.md`](setup/PRIVACY_PAGE.md) | Owner guide. Deployed by hand with `backend/wrangler.privacy.toml` |
| Weekend alerts push plan: APNs from the Worker, no Firebase, owner-only items | [`docs/proposals/WEEKEND_ALERTS_PUSH.md`](proposals/WEEKEND_ALERTS_PUSH.md) | Proposed (#98). Nothing built; toggle stays hidden without a paid Apple team |
| Release builds: dart-define environments, personal-team signing, obfuscated builds | [`docs/RELEASE.md`](RELEASE.md) | Approved (#108). Keys stay in untracked files; see `config/*.example` and `ios/Flutter/Signing.xcconfig.example` |
| Infrastructure: app/backend components, flows, environments, status and operating checks | [`docs/INFRASTRUCTURE.md`](INFRASTRUCTURE.md) | Current implementation and approved target; live account state is explicitly marked when unverified |
| Privacy policy: what data the app collects, who receives it, why, how long, deletion, ICO complaints, planned features not built | [`docs/PRIVACY.md`](PRIVACY.md) | Draft 2026-12-17. Lines marked OWNER need the owner's details before publishing. Change it in the same PR as any change to data collection |
| App Store privacy answers: each data type, the answer, the code behind it, account deletion, the policy URL step, owner-only items | [`docs/APP_STORE_PRIVACY.md`](APP_STORE_PRIVACY.md) | Written 2026-12-17. Change it with `PRIVACY.md` |
| Crash reporting recommendation (Firebase-free options compared on cost, privacy and setup) | [`docs/proposals/CRASH_REPORTING.md`](proposals/CRASH_REPORTING.md) | Proposed, waiting for the owner; no SDK added (#113) |
| Coordination with ChatGPT (holds, allow-listed login, merge conditions) | [`docs/COORDINATION.md`](COORDINATION.md) | Approved for activation (2026-12-04). Takes effect only when the global protocol is installed and verified and the local delegation record exists. Holds on #9 and #11 are superseded for the factory on 2026-12-04 |

Product decisions (including the approved product vision) stay in the decision log in `PRODUCT.md`. Design decisions go in `docs/DECISIONS.md`. Do not copy a decision into both.

An approved product item never approves the visual direction built on it. For example, "experience first" is approved, but the Discover layout that expresses it is Proposed until it is selected: by the user, or by the software factory under the delegation in `CLAUDE.md`.

## Dependency updates

Dependabot (`.github/dependabot.yml`) opens update PRs weekly for three ecosystems: `pub` at the repo root, `npm` in `backend/`, and `github-actions`. Minor and patch updates are grouped per ecosystem. Each major update is a separate PR. Dependabot PRs carry no `factory` label, and the user merges them. A major version bump still follows the reserved-decision rule in `CLAUDE.md` (new dependencies and major versions need the user's decision). Security updates are a repository setting (Settings > Advanced Security), not part of the config file; whether they are enabled is unverified until the owner checks it.

## Reading order by role

Read the documents for your role at the start of every session. Establish context from the repository, not from earlier chat history.

- **Product agents:** `PRODUCT.md`, `docs/PRODUCT_VISION.md`.
- **Designers:** `docs/PRODUCT_VISION.md`, `DESIGN.md`; earlier design documents are history.
- **Developers (before UI work):** `DESIGN.md` and `CLAUDE.md`; the earlier screen specifications are historical.
- **Reviewers:** `CLAUDE.md` and `DESIGN.md` when the change touches UI.

The documentation rules were in `AGENTS.md`, removed from `main` on 2026-12-04. This index is the current reference.
