# Google Maps key for iOS (owner guide)

> **History (2026-12-14).** The app no longer uses Google Maps or any map key. The map is MapLibre with free OpenFreeMap tiles (see `docs/DECISIONS.md`). This page is kept as history only.

Issue #172. Follow these steps by hand. They make a Google Maps key that only works in the Sidequest iPhone app, and store it on your Mac in a file Git ignores.

## Read this first

- **iOS native wiring is not done.** The iPhone app does not pass a key to Google yet (`GMSServices.provideAPIKey` is not called). Wiring it is a separate code task. Until it lands, the key alone does **not** show real Google tiles on iPhone. The app keeps drawing its fallback map.
- **Real tiles on iPhone are unverified.** Nobody has checked them on a phone. That check needs the wiring task, then you, with the app on your iPhone.
- Never paste a real key into a chat, an issue, a commit or a doc. This guide uses placeholders like `<your key>`.
- The key goes in ignored config only (step 8).

## What you need

- A Google account and a payment card (Google requires billing for Maps, even with free usage).
- The app's bundle id: `com.lucaas.sidequest`. It comes from `PRODUCT_BUNDLE_IDENTIFIER` for the Runner app in `ios/Runner.xcodeproj/project.pbxproj`. (`com.lucaas.sidequest.RunnerTests` is the test target; do not use it.) Check it again if the app is renamed.

## Steps

1. Open <https://console.cloud.google.com/> and sign in.
2. Create a project: project picker > **New project**. Name it `sidequest` (any name works). Select it.
3. Link billing: **Billing** > link a billing account to the project.
4. Enable only one API: **APIs & Services > Library**, search for **Maps SDK for iOS**, click **Enable**. Do not enable other Maps APIs.
5. Create the key: **APIs & Services > Credentials > Create credentials > API key**. Copy it somewhere private for a moment. Do not close the dialog yet; click **Edit API key** (or open the key from the list).
6. Restrict the key:
   1. Name it `sidequest-ios`.
   2. Under **Application restrictions**, choose **iOS apps**. Click **Add an item** and enter the bundle id `com.lucaas.sidequest`.
   3. Under **API restrictions**, choose **Restrict key** and tick only **Maps SDK for iOS**.
   4. Click **Save**. Restrictions can take a few minutes to apply.
7. Set a budget alert with no spending: **Billing > Budgets & alerts > Create budget**.
   1. Scope: the `sidequest` project only.
   2. Amount: a target amount of `1` (your currency). Choose the smallest amount the form accepts.
   3. Alert thresholds: 50%, 90% and 100%, by email to you.
   4. Note: a budget alert only emails you. It does not stop spending. To cap use, also open **APIs & Services > Maps SDK for iOS > Quotas & System Limits** and lower the daily request limit.
8. Store the key in ignored config. Copy the example and fill in `MAPS_API_KEY`:
   ```bash
   cp config/staging.json.example config/staging.json
   ```
   Edit `config/staging.json` and put your key in the `MAPS_API_KEY` value (`"<your key>"`). Use `config/production.json` the same way for release builds.
9. Safety check: confirm Git ignores the file.
   ```bash
   git check-ignore -v config/staging.json
   ```
   It must print a line naming `.gitignore` and the path. If it prints nothing, stop: the file is not ignored. Do not commit until fixed. Run the same command for `config/production.json` if you use it.
10. Check nothing is staged by mistake (prints only file names):
    ```bash
    git status --short config/
    ```
    Only `.example` files may ever appear there, and only if you edited them. Never put a key in an `.example` file.

## Using the key

`docs/RELEASE.md` explains how a build reads the config file (`--dart-define-from-file`). Passing the key to an iPhone build does nothing visible until the native wiring task is done. See [Google Maps key](../MAPS_API_KEY.md) for the current state of each platform.

## If the key leaks

Rotate it (see [Secrets](../SECRETS.md)): create a new key with the same restrictions, update `config/*.json`, then delete the old key in the console.

## Not covered here

- Wiring the key into the iOS app (a later code task; the unsigned iOS CI build must stay green without a key).
- The Android key (see [Google Maps key](../MAPS_API_KEY.md)).
