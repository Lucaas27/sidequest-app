# Weekend alerts push plan (no Firebase)

**Status: Proposed** (issue [#98](https://github.com/Lucaas27/sidequest-app/issues/98)). Nothing here is built. Do not write it into code until the owner decides. This is a plan only: no code, package or setting changes come with it.

## What this is

Weekend alerts would tell a person on Friday that there are things to do nearby. Sidequest would send them straight to Apple's push service (APNs) from the Cloudflare Worker. There is no Firebase and no third-party push product.

## Why the toggle is hidden today

Push Notifications is a paid-team capability. A free personal Apple team can't sign it (see [Capabilities and entitlements in RELEASE.md](../RELEASE.md#capabilities-and-entitlements)). So:

- The alerts toggle and the whole feature stay hidden unless `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST` is `YES`. That flag is only `YES` for a paid team.
- On free-team builds, which are the only builds today, Profile shows no alerts switch and the app never asks for notification permission.
- The toggle only returns together with working push. The "No settings without a working feature" decision applies: the earlier toggle and its `weekendAlerts` preference were removed because nothing used them. The #98 work adds its own toggle and preference key in the same change that makes push work, not before.

## The plan, in numbered steps

Each step is a later piece of work. Stop after any step if the owner prefers.

1. **Owner prerequisites.** Join the paid Apple Developer Program and create an APNs key (see "What needs the owner").
2. **Turn on the capability.** Set `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = YES` in the ignored `ios/Flutter/Signing.xcconfig`. The Push Notifications entitlement is then signed. The iOS CI job stays key-free and unsigned, and must stay green with the default `NO`.
3. **Ask permission in the app.** Behind an interface (for example `PushService`) with a fake in tests, the app asks iOS for notification permission only when the person turns the alerts toggle on. The toggle is built only when the flag is `YES`. Add the notification permission text to `Info.plist` in the same change (see RELEASE.md).
4. **Get the device token.** iOS gives the app a device token after permission. The app sends it to the Worker.
5. **Register the token.** A new Worker route, for example `POST /v1/me/push-token`, stores the token with the person's alert choice and rough area (a city or region, never a precise position). It needs the signed-in identity from Guest sign-in ([#96](https://github.com/Lucaas27/sidequest-app/issues/96)) and the API protection from [#99](https://github.com/Lucaas27/sidequest-app/issues/99). A matching delete route removes the token when the person turns alerts off, signs out or deletes their data ([#110](https://github.com/Lucaas27/sidequest-app/issues/110)). Where tokens are stored (Supabase table or Cloudflare KV) is a decision for the owner when this step starts.
6. **Add a scheduled trigger.** The Worker already has a daily cron for provider refresh. Add a second cron, for example Friday 16:00 UTC, in `wrangler.toml`. A weekly schedule keeps usage small. Time zones: send in batches by region so the alert lands in the afternoon locally.
7. **Pick what to send.** For each registered area, the scheduled handler uses the same activity search the app uses and picks a few weekend items. If there is nothing worth sending, it sends nothing.
8. **Send through APNs directly.** The Worker signs a short-lived JWT (ES256, WebCrypto) with the `.p8` key and sends an HTTP/2 request to Apple's push server for each token. This uses WebCrypto and `fetch` only, in the same way as the planned token checks, so no new npm package is needed. Use Apple's sandbox host for development builds and the production host for TestFlight and App Store builds.
9. **Clean up bad tokens.** If APNs says a token is no longer valid, the Worker deletes it. This keeps the list small and avoids wasted sends.
10. **Test with fakes.** Worker tests use a fake APNs server and locally generated keys, with no real key. App tests use a fake `PushService`. Real delivery is checked by the owner on a phone and recorded as owner-verified, like #112.

## Secrets

The `.p8` key, its key ID and the Apple team ID are secrets or secret-adjacent. They live as Worker secrets (`wrangler secret put <NAME>`), never in the repo, config files or the app. When this is built, add a row to [SECRETS.md](../SECRETS.md) with where they live and how to rotate (create a new APNs key in the Apple developer account, update the Worker secrets, revoke the old key). Checks must print only a status code or a count, never the key.

## What needs the owner

- **A paid Apple Developer Program team.** The free personal team can't sign Push Notifications. Cost and joining are the owner's decision.
- **An APNs key (`.p8`)** made in the Apple developer account, with its key ID and team ID, stored as Worker secrets by the owner.
- **Push Notifications capability** on the app ID `com.lucaas.sidequest`, and the flag set to `YES` on the owner's Mac.
- **New packages.** The plan needs none: APNs is called with `fetch` and WebCrypto in the Worker. The app side needs a way to ask for permission and get the device token. That may be a new Flutter package (for example `flutter_local_notifications` or a small push plugin) or a small piece of native code. Any new dependency is reserved to the owner and needs approval first.
- **Where to keep tokens** (Supabase or KV) and **the send schedule**.
- **A real-phone check** that an alert arrives. The factory has no device and no Xcode.

## What this plan does not do

- It does not use Firebase, Firebase Cloud Messaging or any paid push service.
- It does not change `ios/`, `pubspec.yaml`, the Worker or any setting.
- It does not claim alerts work. Until it is built and the owner checks it on a phone, push stays deferred.

## Related

- [RELEASE.md: Capabilities and entitlements](../RELEASE.md#capabilities-and-entitlements)
- [INFRASTRUCTURE.md](../INFRASTRUCTURE.md)
- [STATUS.md](../STATUS.md)
