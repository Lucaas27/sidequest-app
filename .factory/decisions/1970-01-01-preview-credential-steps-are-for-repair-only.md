# Preview credential steps are for repair only

Recorded 1970-01-01 by the software factory, job `fcbcd46b-2c84-4492-a16a-7b75beae166d`.

## Context

On 2026-12-15 the owner's review said the preview already works (run 49528035190 deployed and passed the Access checks) and the guide must not ask for existing tokens or suggest extra token permissions.

## Decision

docs/setup/WEB_PREVIEW.md puts the working setup and phone steps first. Steps about secrets, Access and the Custom Domain sit under a section for when something breaks, and they describe what to put back. They do not ask the owner to paste a token, add permissions by name or make a new token. The only privacy check offered is scripts/preview-access.ts, because it checks the exact Access team and login path. A plain curl status code is not offered as proof.

## Consequences

Do not add token-reading commands, permission lists or plain curl 302 checks back to the guide. Shell examples must not contain bare angle-bracket placeholders.
