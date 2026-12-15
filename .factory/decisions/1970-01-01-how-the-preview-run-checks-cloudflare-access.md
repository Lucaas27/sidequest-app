# How the preview run checks Cloudflare Access

Recorded 1970-01-01 by the software factory, job `cb6bc51a-3203-4836-887e-ac5ee860b639`.

## Context

Access is turned on by the owner in the dashboard, so the workflow cannot assume it.

## Decision

After the deploy, curl the address without following redirects, with a few retries while it answers 000, 404 or 5xx. A redirect whose host is cloudflareaccess.com or a subdomain of it, or a 401 or 403 answer, counts as protected. A 200 answer gives a warning that the preview is open to everyone. Anything else gives a warning. The check never fails the run and writes the address and result to the job summary.

## Consequences

A green run can still be an open preview. Read the summary's Access check line.
