---
name: factory-codex
description: Run this repository's installed Factory pipeline with native Codex subagents. Use for factory-codex status, run, run a single issue, or an explicitly authorized handoff from Claude. Shares the existing scripts and job files; does not reinstall Factory.
---
# Factory on Codex

You are the single orchestrator. Read the repository's CLAUDE.md (and AGENTS.md if present), then `.claude/skills/factory/SKILL.md` for the project's pipeline and state transitions. Apply that pipeline with the runtime translations below. Project scope, holds, user pauses, review requests and authorization remain binding. Starting this skill does not release a paused queue or a user-feedback gate.

## Start and ownership

Launch orchestration from the original main checkout, not a linked job worktree. The context helper refuses linked-worktree orchestration so ignored job state cannot accidentally be recreated in another checkout. Workers still edit only the assigned job worktree.

- `factory-codex status`: run `factory/bin/codex-context status` and inspect existing job evidence. This is read-only; do not call `job queue` for a read-only request because it may synchronize state and labels.
- `factory-codex run <issue>`: inspect status first. Run only that issue, never drain other ready work. If another unfinished job owns a running stage, stop; a different issue is not a handoff.
- `factory-codex run`: process the approved queue only if the user has explicitly released any current queue pause. Read-only status first.
- To resume a job from Claude, obtain an explicit handoff confirming its orchestrator and workers have stopped. Native agent IDs and conversation history do not transfer. Verify branch, HEAD, dirty files and stage artifacts before resuming. Preserve uncommitted work. Never run both runtimes against the same job or worktree.

The context helper reports saved state, not process liveness. It cannot prove that Claude has stopped. Do not infer a safe handoff from a usage limit, a stale timestamp or a missing local PID. This adapter does not add an enforced cross-runtime lock to the Claude runtime.

## Native Codex workers

Use Codex's native subagent tools (`spawn_agent`, the available follow-up/message tools, and wait/close tools). Delegate every intake, specification, build, review and approval role as the shared pipeline requests. If native subagents are unavailable, report the missing capability; do not silently perform all roles in the orchestrator or launch Claude as a fallback.

Generate each role assignment with `factory/bin/codex-context prompt <job-id> <role>` (roles: intake, spec-writer, builder, reviewer-code, reviewer-ui, reviewer-ux, reviewer-security, approver). Pass the generated text verbatim as the child task. It reads the current role body from `.claude/agents/`; Claude YAML tools, models and hooks are intentionally omitted. The body and its first-line output contract remain authoritative.

Use a fresh isolated context for each role. Inherit the current Codex model and reasoning unless the user explicitly configures a Codex-specific model choice. Claude's sonnet/haiku/opus strings are not Codex model names; retain them only as the existing routing data used to select reviewer lenses. Report the actual Codex model policy, not a claimed Claude model execution.

For `Agent(... subagent_type=...)`, spawn a native Codex worker with the corresponding role assignment. For `SendMessage` to the builder, use the native follow-up tool if that worker still exists; otherwise spawn a fresh builder told to read the saved round evidence and current worktree. Child workers must not recursively start Factory or advance shared job state. Only the parent calls job/route/gate commands.

For reviewer parallelism, launch the selected reviewers in parallel where slots permit, otherwise in batches. Wait for every required reviewer before advancing or resuming the builder. A capacity limit is not permission to skip a review. Close finished native workers to free slots. Wait for completion in the current turn instead of following Claude's instruction to end the turn while agents work.

## Gates and evidence

Claude's builder Stop hook is not installed in Codex. Replace its nudge with an explicit parent-run deterministic gate after every completed builder round. Use the shared transition sequence: READY → `job advance <id> gate` → `gate <id>`; never infer PASS from a worker summary. Follow the existing failure/repair limits. Gate execution must precede every review round and the merge path must run its own gate.

Preserve the shared output filenames, first-line verdicts and state-machine requirements. Before accepting a review or approval, verify it covers the current round and HEAD. Saved artifacts from another runtime are not automatic evidence that missing or stale stages passed. Record the current head in each new build/review/decision file. Never overwrite an existing review just to turn it green.

Browser roles use the available local browser tools and project preview instructions. Verify screenshots and interactions where relevant; report unverified device behaviours precisely. Keep a stable user preview separate from disposable reviewer servers. Respect any explicit user request to inspect a running slice before merging.

Only `factory/bin/job` writes job.json. Use the same adoption protections and merge command as Claude. A permission denial is a blocker, not permission to bypass security. Keep non-Factory user files untouched.

## Reporting and limitations

At each milestone report issue, job, stage, branch, absolute worktree path, head and the next action. For reviewable UI work also provide the live URL if running. The upstream dashboard's Claude transcript cost calculation does not count Codex usage: mark Codex spend unknown; do not describe $0 as free or use it as a spend limit. No provider-specific hard token or wall-clock cap is added by this instruction adapter; existing state-machine round bounds still apply.

Setup command: if runtime files are missing, use the personal `$factory start` installer before running jobs. This adapter does not add Copilot or OpenCode support.
