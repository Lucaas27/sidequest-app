# Web preview owner guide lives in docs/setup/WEB_PREVIEW.md

Recorded 1970-01-01 by the software factory, job `fcbcd46b-2c84-4492-a16a-7b75beae166d`.

## Context

The preview guide was docs/setup/PREVIEW.md; job 5 of the preview goal asked for one page with the one-time steps and phone steps.

## Decision

docs/setup/PREVIEW.md was renamed to docs/setup/WEB_PREVIEW.md and is the only preview guide. scripts/preview/README.md explains the local Tailscale copy as a fallback and links to it.

## Consequences

Change preview steps in WEB_PREVIEW.md only, and keep it matching web-preview.yml. Do not document a PREVIEW_URL variable or a workers.dev address; neither exists.
