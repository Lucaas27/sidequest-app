# Web first-load speed

How long the web preview takes to show the first Discover results on a phone, what was removed, and what still slows it down.

## How it is measured

`scripts/perf/measure_startup.mjs` opens a built web app in headless Chromium at 390 px wide, with the cache off, 4x slower CPU, 9 Mbps and 170 ms delay. It serves the build over https with brotli compression (as Cloudflare does) and answers `/v1/*` with fixed sample data after a 150 ms pause (the staging response time). It picks London in the first-visit dialogs and stops the clock when the first result is on screen. The build must use `ACTIVITY_SOURCE=api` and `API_BASE_URL=https://127.0.0.1:8443`.

```bash
flutter build web --release --dart-define=ACTIVITY_SOURCE=api --dart-define=API_BASE_URL=https://127.0.0.1:8443
node scripts/perf/measure_startup.mjs build/web 3 label
```

The real staging API is behind Cloudflare Access and could not be reached from the job, so its speed is the 150 ms stand-in.

## Result (2026-12-15, three cold runs each, this machine)

| | Before | After |
|---|---|---|
| Median time to first result | 12.9 s | 11.8 s |
| Median time to the first dialog | 9.95 s | 8.90 s |
| Data sent before the first result | 4.48 MB | 3.13 MB |
| Font files fetched | 15 | 9 |

The numbers are slower than the 9.3 s in the original report because this machine is slower; compare before with after, not with that figure.

## What was removed

The icon package (`lucide_icons_flutter`) lists seven fonts. The app imports only `lucide_icons.dart`, which uses the plain `Lucide` font. The six weight fonts (`Lucide100` to `Lucide600`, 1.34 MB sent) were never used, but the browser downloaded all of them before drawing anything.

Proof they are unused: no file in `lib/` imports a weight set, and the built `main.dart.js` never mentions `Lucide100` to `Lucide600`. A Flutter test checks the import rule.

`scripts/web/prune_unused_fonts.mjs` removes them from the built app (the web preview workflow runs it, then runs it again with `--check`). It refuses to prune if `main.dart.js` mentions one. Native builds are not touched. The package and every icon stay as they were.

## What still limits the first load

- `main.dart.js` (3.5 MB raw, about 0.9 MB sent) must download and run on a slow CPU. About 9 s of the total passes before the first screen.
- CanvasKit (about 1.57 MB sent) comes from `gstatic.com`. It was left alone.
- `index.html` fetches the MapLibre stylesheet from `unpkg.com` for every visitor, although the map is a secondary screen. It could load only when the map opens. This was not measured here (no internet), so it is an option only.
- The data request is about 1.2 s of 11.8 s, so the API is not the main cost.
- A first visit shows a location dialog, then a city list, before any results.

Options for a later job: lazy-load the map and its stylesheet, or split `main.dart.js` with deferred imports. Either one changes app code and needs its own measurement.
