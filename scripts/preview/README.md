# Local copy of the web preview

The usual way to see the preview is the private address
`https://sidequest-preview.lucasgomes.dev`. The workflow
`.github/workflows/web-preview.yml` publishes it on every push to `main`. Setup
and phone steps: [docs/setup/WEB_PREVIEW.md](../../docs/setup/WEB_PREVIEW.md).

These scripts are a fallback. They serve the same build from your own machine,
on its Tailscale address only.

- `fetch_latest.sh <empty-dir>`: downloads the `web-preview` build from the
  newest successful run (needs a signed-in `gh`). Each build is kept for 3 days.
- `serve.sh`: serves it on `PREVIEW_BIND_ADDR` (a Tailscale address) and
  `PREVIEW_PORT` (default 8080). Settings can go in the ignored file
  `.preview/preview.env`.
- `stop.sh`: stops that server.

The build calls the API at `https://sidequest-preview.lucasgomes.dev/v1/...`,
which is behind Cloudflare Access. A copy served from another address cannot
pass Access, so it shows no activities. Use it to check layout and screens;
use the private address for real staging activities.
