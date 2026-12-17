# Web first-load speed

How long the web preview takes to show the first Discover results on a phone, what was removed, and what still slows it down.

## How it is measured

`scripts/perf/measure_startup.mjs` opens a built web app in headless Chromium at 390 px wide, with the cache off, 4x slower CPU, 9 Mbps and 170 ms delay. It serves the build over https with brotli compression (as Cloudflare does) and answers `/v1/*` with fixed sample data after a 150 ms pause (the staging response time). It picks London in the first-visit dialogs and stops the clock when the first result is on screen. The bytes reported are only the requests that had finished at that moment, not anything after it.

The build must use `ACTIVITY_SOURCE=api` and `API_BASE_URL=https://127.0.0.1:8443`.

### Setup from a fresh checkout

Needs Node 18 or newer and `openssl` (for a throwaway https certificate). Nothing is added to the app.

```bash
# 1. Playwright and Chromium, in a scratch folder outside the repository
mkdir -p ~/pw-scratch && cd ~/pw-scratch && npm install --no-save playwright && npx playwright install chromium
export PLAYWRIGHT_MODULE=~/pw-scratch/node_modules/playwright
# Optional: use a browser you already have
# export CHROMIUM_PATH=/path/to/chrome        (or PLAYWRIGHT_BROWSERS_PATH=/path/to/browsers)
# Optional: your own certificate instead of a generated one
# export TLS_KEY=/path/key.pem TLS_CERT=/path/cert.pem

# 2. Build, then measure (run from the repository)
flutter build web --release --dart-define=ACTIVITY_SOURCE=api --dart-define=API_BASE_URL=https://127.0.0.1:8443
cp -r build/web /tmp/web-before                       # before pruning
cp -r build/web /tmp/web-after && node scripts/web/prune_unused_fonts.mjs /tmp/web-after
node scripts/perf/measure_startup.mjs /tmp/web-before 3 before
node scripts/perf/measure_startup.mjs /tmp/web-after 3 after
```

If Playwright is installed in the repository folder or globally, `PLAYWRIGHT_MODULE` is not needed. Ports 8443 and 8444 must be free. Measure before and after on the same machine, one after the other.

The real staging API is behind Cloudflare Access and could not be reached from the job, so its speed is the 150 ms stand-in.

### Release smoke test

`scripts/perf/smoke_release.mjs <pruned build dir> [folder for screenshots]` runs on the pruned files, in a cold first visit and then after a reload, with the same setup as above. Its fixture has twelve London items: one with a real photo (served from a second origin with no CORS header, like the Skiddle host), one whose photo is missing (404), the rest without a photo, and a known host link (`https://events.example.test/london-jazz`) that is captured, never opened. It fails unless:

- London results show, on the first visit and after the reload;
- the real photo loads on the card, on the detail screen and after the reload, and the missing photo shows the placeholder;
- "Get tickets" opens exactly the known host link;
- no app file answers 404, no weight font is requested, the plain Lucide font is, and nothing else fails or logs an error.

## Result (2026-12-15, three cold runs each, this machine)

| | Before | After |
|---|---|---|
| Median time to first result | 12.9 s | 11.8 s |
| Median time to the first dialog | 9.95 s | 8.90 s |
| Data sent by the first result (requests finished by then) | 4.48 MB | 3.13 MB |
| Font files fetched | 15 | 9 |

The numbers are slower than the 9.3 s in the original report because this machine is slower; compare before with after, not with that figure.

## What was removed

The icon package (`lucide_icons_flutter`) lists seven fonts. The app imports only `lucide_icons.dart`, which uses the plain `Lucide` font. The six weight fonts (`Lucide100` to `Lucide600`, 1.34 MB sent) were never used, but the browser downloaded all of them before drawing anything.

Does the build still point at the deleted files? Checked on 2026-12-15 with Flutter 3.50.3 (CI pins 3.50.1; same 3.50 line):

- `flutter_service_worker.js` is a 784-byte stub that only unregisters itself. It has no list of files to cache, so nothing in it names a font.
- `FontManifest.json` is rewritten by the script, so the browser never asks for the six fonts.
- `AssetManifest.bin` still lists the six file names. It is only a lookup table for `Image.asset` and similar, and nothing fetches those files at startup. The smoke test saw no request and no 404 for them, so it was left alone.

Proof they are unused: no file in `lib/` imports a weight set, and the built `main.dart.js` never mentions `Lucide100` to `Lucide600`. A Flutter test checks the import rule.

`scripts/web/prune_unused_fonts.mjs` removes them from the built app (the web preview workflow runs it, then runs it again with `--check`). It refuses to prune if `main.dart.js` mentions one. Native builds are not touched. The package and every icon stay as they were.

## What still limits the first load

- `main.dart.js` (3.5 MB raw, about 0.9 MB sent) must download and run on a slow CPU. About 9 s of the total passes before the first screen.
- CanvasKit (about 1.57 MB sent) comes from `gstatic.com`. It was left alone.
- `index.html` fetches the MapLibre stylesheet from `unpkg.com` for every visitor, although the map is a secondary screen. It could load only when the map opens. This was not measured here (no internet), so it is an option only.
- The data request is about 1.2 s of 11.8 s, so the API is not the main cost.
- A first visit shows a location dialog, then a city list, before any results.

Options for a later job: lazy-load the map and its stylesheet, or split `main.dart.js` with deferred imports. Either one changes app code and needs its own measurement.

## Event page availability check

`scripts/perf/availability_release.mjs <build/web> [folder for screenshots]` checks the event page in a release build, at 390 px wide, from Discover to the detail page. Build with `API_BASE_URL=https://127.0.0.1:8443`, as above. Each case is a fresh page with one event, and the fixture server answers the detail lookup as the case says:

| Case | Lookup answer | Expected page |
| --- | --- | --- |
| Old Worker, Skiddle event | 404 | details and Get tickets, no warning |
| New Worker, Skiddle event | 501 | details and Get tickets, no warning |
| Temporary failure | 503, then 200 on Try again | banner with Try again, Get tickets kept; banner goes after retry |
| Unknown provider id | 404 | details and Get tickets, no warning |
| Confirmed removal (Ticketmaster id) | 404 | "No longer listed", no Get tickets |
| Normal booking | 200 | Get tickets opens the host link |

It also prints the time from the tap to the page content, and the longest pause of the page after the tap. Those are from headless Chromium on the build machine, without throttling. They say nothing about iPhone Safari.

Limits: a 404 for a Ticketmaster or Geoapify id cannot tell a removed event from an id the provider could not use, so the page says the host "may have been removed". Only ids with the `tm:`, `viator:` and `place:geoapify:` prefixes can show that state.

### Discover photo evidence

`scripts/perf/discover_photos_release.mjs <build dir> <proof dir> <before|after>` runs the same fixture against a release build of `main` and of a branch, at 320 and 390 px wide. The fixture photos are JPEGs that Chromium draws at the size written in the URL, so source size and bytes are real for the fixture but not for live provider photos. Four scenarios: `sharp` (first result has a 1024x576 photo), `lowres` (300x200, too small), `failed` (the photo answers 404) and `missing` (no photo). Item 3 has a broken thumbnail and item 4 has no photo in every scenario.

For each case it records the photo requests and bytes of the first view and the source and drawn size of each photo. It also checks, and exits with an error on the branch (label `after`) if any check fails: the first view shows the first results in fixture order; only the `sharp` case has one large photo and no other case does; scrolling reaches all 18 events, loads the second page, repeats nothing and keeps the order; saving shows the saved state; opening the first card shows its detail page; going back keeps the same cards, order and saved state; the Outdoors filter shows exactly the Outdoors titles in order with no repeat and no large photo.

On a label starting with `before` (main) the same checks print `WARN` and do not fail the run, because main has no featured photo and its timing in this fixture is less steady. Set `GATE=1` to make them fail there too.

It then measures cold load: `RUNS` (default 5, 0 to skip) fresh browser contexts per case, cache off, 4x slower CPU, 9 Mbps and 170 ms delay, from navigation to the first result title (this includes picking London) and to the first fixture photo drawn. Compare `main` and the branch on the same machine in the same session. Setup is the same as above. It is headless Chromium on Linux, not Safari.

## Phone-size check

One command takes screenshots of the release web app at 375x667 and 390x844. Use it for every change a person can see:

```bash
node scripts/perf/phone_check.mjs                  # every screen
node scripts/perf/phone_check.mjs explore detail   # only these
```

Screens: `explore`, `filters`, `detail`, `quiz`, `map`, `saved`, `profile`, plus these that cover more states:

| Screen | What it shows | Fixture answer |
| --- | --- | --- |
| `welcome` | The first-launch welcome page. Every other screen starts as someone who has already seen it | normal |
| `location` | The location explanation, before the phone is asked | normal |
| `city` | The city picker, opened from the explanation | normal |
| `delete` | Profile, then the 'Delete my data?' confirmation (signed-out wording) | normal |
| `signin` | Profile, then the sign-in sheet. Needs `--accounts` | normal |
| `explore-empty` | Explore with no activities | `empty` |
| `explore-error` | Explore after a failed load, with Retry | `error` |
| `explore-slow` | Explore while the list is still loading | `slow` |
| `saved-spots` | Saves the first activity, then opens Saved | normal |
| `signin-code` | Sign-in sheet after sending the code. Needs `--accounts` | normal |
| `signin-wrong` | Code step after a wrong code. Needs `--accounts` | normal |
| `signin-busy` | Email step with 'Too many tries' (the fixture answers 429 to `busy@` emails). Needs `--accounts` | normal |
| `signin-bad` | Email step with 'does not look right' (`bad@` emails). Needs `--accounts` | normal |
| `signin-wait` | Email step while the code is being sent (`slow@` emails wait 20 s). Needs `--accounts` | normal |
| `explore-offline` | Loads normally, then the test server drops the connection and the page reloads: the feed shows the stored results with the 'Showing results from ... may be out of date' note and Try again | normal, then `offline` |
| `saved-offline` | Saves the first activity, drops the connection, reloads, opens Saved and then the saved spot: the detail page shows its 'Saved earlier' note | normal, then `offline` |
| `explore-nocache` | First visit with the connection down and nothing stored: 'Nothing loaded yet' with Retry. Looks the same as `explore-error` | `offline` |
| `saved-empty` | Saved tab with nothing saved | normal |
| `no-results` | Filters applied (Tonight) over an empty list: 'No spots match these filters' | `empty` |
| `filters-empty` | Filters sheet opened over an empty Explore | `empty` |

With no names, every screen runs except `signin`, which needs `--accounts`. For anything else, give a name and the labels to tap, starting from Explore. The word `scroll` moves the page down by 400 px, and a label that starts with `show:` scrolls to that label without tapping it, and a label that starts with `type:` types that text into the focused field:

```bash
node scripts/perf/phone_check.mjs "tonight=Filters>Tonight>Show spots" "detail-low=Sample Activity 0>scroll"
```

| Option | Use |
| --- | --- |
| `--out <dir>` | Save the pictures there, for example `"$FACTORY_PROOF_DIR"`. Default: `build/phone-check/shots` (git-ignored) |
| `--privacy-url <https address>` | Build with `PRIVACY_POLICY_URL` set, so Profile shows the 'Privacy policy' row |
| `--feedback-email <address>` | Build with `FEEDBACK_EMAIL` set (use a made-up one such as `testers@example.com`), so Profile shows the 'Feedback' row and the `profile-feedback` screen runs. Opening the mail app is not tested |
| `--mode normal\|empty\|error\|slow\|offline` | Make the fixture answer that way for every screen. Empty: no activities. Error: an HTTP 500. Slow: 20 seconds. Offline: the connection is dropped for list and detail requests. Without it each screen uses its own mode, as in the table above |
| `--accounts` | Build with fake Supabase settings, made at run time and never saved in a file, so Profile shows 'Sign in or create account'. The fixture answers the sign-in calls itself, so nothing outside the machine is contacted. Without it accounts stay off |
| `--api-url <https address>` | Build against a real API instead of the fixture's data, for a place that can reach staging. Plain https only, no path. The fixture modes do not apply then, and screens that name a sample activity (`detail`) will not work: use `"name=Label>Label"` with a title you know. Say in your report which data you saw |
| `--prefix before-` | Put text in front of the file names, for before and after pictures |
| `--items <file.json>` | Replace the sample activities with your own list, in the shape of `sampleItems()` in `fixture.mjs` |

**Build.** The first run builds the app into `build/phone-check/web`; that took 3.5 to 6 minutes on a 2-core machine. Later runs reuse it until a file in `lib/`, `web/`, `assets/`, `scripts/web/` or the pubspec files changes. Run it in the background with a time limit. Delete `build/phone-check` to force a new build.

**It fails when** the page reports an error, an app file is missing, a screen or label does not appear, or the page is one flat colour. It cannot judge the layout: look at the pictures.

**Needs** Flutter 3.50.1, Node 20 or newer, `openssl`, free ports 8443 and 8444, and Playwright with Chromium. It looks for Playwright in `PLAYWRIGHT_MODULE`, then near the repository, then in the global npm folder. `CHROMIUM_PATH` picks one browser file and `PLAYWRIGHT_BROWSERS_PATH` a browsers folder (`/opt/pw-browsers` is used if it exists). See "Setup from a fresh checkout" above. Nothing is added to the app.

**Limits**

- Offline means the test server closes the connection with no answer. It is not a real loss of signal, and Chromium's own offline handling, airplane mode and a phone switching networks are not shown. The two-step screens (`explore-offline`, `saved-offline`) reload the page, so they show what the app reads back from its stored copy, not a live drop.
- It is Chromium, not Safari. Real iPhone rendering, touch feel, safe areas and fonts are not covered.
- Nothing outside the machine is contacted, so the map screen shows its controls without streets or price pins.
- The API is sample data and ignores filters: the filter controls change, the list does not.
- Accounts are off unless you pass `--accounts`. Then the sheet opens and the code step can be reached, but no real email or code is checked. `--accounts`, `--privacy-url` and `--feedback-email` change the build, so each different set of options builds again.
- With `--api-url`, `/v1/me` calls go to that API with no sign-in, so they answer 401 and Profile shows signed out.
- Drawing files come from the build instead of Google's CDN. Otherwise it is built like the web preview.
