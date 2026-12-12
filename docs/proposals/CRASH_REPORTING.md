# Crash reporting recommendation

Status: **Proposed. Waiting for the owner.** Issue: [#113](https://github.com/Lucaas27/sidequest-app/issues/113).

No crash-reporting SDK is added by this document. `pubspec.yaml`, `pubspec.lock` and `lib/` are unchanged.

## What we need

Know when the app crashes on a real phone, with no Firebase, no budget and a free personal Apple team. The app has no accounts yet and sends no analytics ([#106](https://github.com/Lucaas27/sidequest-app/issues/106)), so we should keep it that way as far as we can.

## Options

| Option | Cost | What leaves the phone | Setup effort | New dependency? |
|---|---|---|---|---|
| A. Do nothing until TestFlight | Free | Nothing | None | No |
| B. Xcode Organizer and TestFlight crash logs (later) | Free to use. TestFlight needs the paid Apple Developer Program ($99/year), which the owner does not have yet. | Apple collects crash logs only from people who opted in to share diagnostics. Nothing goes to a third party. | Low once on TestFlight: upload a build, then read crashes in Xcode Organizer. | No |
| C. Sentry free tier (Flutter SDK) | Free Developer plan (small monthly event limit, one user). Limits can change, so check before signing up. | Stack traces, device model, OS version and app version go to Sentry servers. Can be limited by turning off screenshots, breadcrumbs and user data. | Medium: make a Sentry account, add a DSN as a build-time setting, wire the SDK in `main()`, add it to docs/SECRETS.md and the privacy text. | Yes: `sentry_flutter` |
| D. Self-written logging to our own Worker | Free on the current Cloudflare plan, within its limits | Only what we choose to send, to our own Worker | High: we build and keep up the collector, rate limits and abuse protection ourselves. Misses native crashes. | No new package, but a lot of new code |

## Comparison in plain words

- **A** is honest and costs nothing, but we would be blind to crashes on the owner's phone.
- **B** is the most private option, but it only works after the app is on TestFlight, which needs the paid program. It is a good later step, not a first one.
- **C** is the only option that works today on a free team and sees native and Dart crashes. The price is a new dependency, an account and some data leaving the phone.
- **D** reinvents a tool and adds a public endpoint to defend. Not worth it.

## Recommendation

**Proposed, waiting for the owner:** do nothing now (option A) and plan on option B when the app moves to TestFlight. Do not add Sentry or any other SDK for now. The app has one user and is not shipped, so a new dependency and an outside data flow are not worth it yet. Revisit option C only if crashes need to be seen before TestFlight, or if TestFlight crash logs prove too thin.

This needs the owner's approval. **No SDK is added by this proposal.** If the owner picks option C, a separate job adds `sentry_flutter` (a new dependency, so approval is required first), keeps the DSN out of the repository, keeps the key-free CI iOS build green, and updates docs/SECRETS.md and the privacy text.

## If approved

- Owner replies on #113 with A+B, or C.
- This file's status changes from Proposed to Approved, and docs/STATUS.md is updated in the same PR.
