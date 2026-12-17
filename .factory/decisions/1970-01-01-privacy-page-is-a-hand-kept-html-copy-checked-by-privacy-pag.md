# Privacy page is a hand-kept HTML copy checked by privacy_page.test.ts

Recorded 1970-01-01 by the software factory, job `ff66e85f-0018-414f-9a70-af2edc49ee67`.

## Context

Job 5 of the privacy goal needed a public policy page with no scripts or outside files.

## Decision

site/privacy/index.html copies docs/PRIVACY.md by hand, with inline CSS only. backend/test/privacy_page.test.ts checks dates, h2 headings, table rows, no scripts or outside files, and that every URL appears in the policy. backend/wrangler.privacy.toml (Worker sidequest-privacy) serves ../site with no route; the owner attaches a hostname.

## Consequences

Edit the policy and the page in one pull request. Relative links in the policy show as plain text on the page. Deploy is by hand, see docs/setup/PRIVACY_PAGE.md.
