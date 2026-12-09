# Release builds (iPhone, personal team)

Sidequest installs on an iPhone from this Mac with a free personal team (#106).
No Apple Developer Program, App Store Connect key or CI signing secret is used.
Nothing in this guide puts a certificate, provisioning profile, password or API
key in the repo.

Installing is always started by you. Nothing runs `scripts/install_ios.sh`
automatically: no hook, CI job or schedule.

## Build environments

Each environment is one JSON file passed with `--dart-define-from-file`. The keys
are `ACTIVITY_SOURCE`, `API_BASE_URL` and `MAPS_API_KEY`.

| File | Tracked | Use |
|---|---|---|
| `config/dev.json` | yes (sample data, no key) | Local builds (the script's default) |
| `config/staging.json` | no, copy `staging.json.example` | Staging builds |
| `config/production.json` | no, copy `production.json.example` | Production builds |

Without a file the app runs on sample data. `ACTIVITY_SOURCE` accepts `sample`
or `api`; any other value stops the app at startup. In `api` mode,
`API_BASE_URL` must be an HTTPS origin (host and optional port, no path,
credentials, query or fragment). A missing or invalid URL shows an error on
launch; API failures never fall back to sample data. Previously fetched API
results may be shown with an offline notice.

`MAPS_API_KEY` is optional: an empty value uses the fallback map. Use a
platform-restricted key when supported; iOS Maps is not wired yet, so even a
key in this file does not enable Google tiles on iPhone. See
[Maps key setup](MAPS_API_KEY.md). Never commit a real key or URL.

### Try real activities on an iPhone

Complete the first-time signing setup below and use an already deployed staging
backend. This walkthrough does not deploy anything. From the repo root:

1. Copy the example to the ignored local file, then edit it privately:

   ```bash
   cp config/staging.json.example config/staging.json
   open -e config/staging.json
   ```

   Keep `ACTIVITY_SOURCE` as `api`. Set `API_BASE_URL` to the staging backend's
   HTTPS origin, for example `https://your-backend.example` (no trailing path).
   Enter a restricted Maps key in `MAPS_API_KEY` if you have one, or leave it
   empty; iPhone currently uses the fallback map either way. The example's
   empty URL deliberately produces an error until filled in. The file is
   ignored by Git; don't paste real values into tracked files or issues.

2. Check the backend is reachable, replacing the example with the same origin:

   ```bash
   bash backend/scripts/smoke-health.sh https://your-backend.example
   ```

   This requests the health endpoint and should print `health ok: 200`. If it
   fails, check the URL and backend before continuing.

3. Unlock and connect the iPhone, then build and install the staging release:

   ```bash
   bash scripts/install_ios.sh --config config/staging.json
   ```

   The script requires a clean tracked worktree, builds with the local settings,
   signs the app and installs it. Choose the phone if prompted. Open Sidequest,
   tap the search bar, select a mood such as Outdoors in the filters, and
   apply them. Check the returned activities; an empty result or loading error
   is possible when the backend has no matching activities. Live provider and
   device verification is tracked in #112.

4. Return to the key-free sample build and install it:

   ```bash
   bash scripts/install_ios.sh --config config/dev.json
   ```

   This rebuilds and replaces the installed app with the sample-data version.
   Settings are baked into each build, so editing the JSON alone does not switch
   the app already on the phone.

## Version and build number

- `pubspec.yaml` `version:` is the marketing version (`0.1.0`).
- The script uses the UTC date and time (`YYYYMMDDHHMMSS`) for the build number.
  It stores the last number in `~/.sidequest/ios-build-number` and advances it
  when necessary, including for repeated runs or a clock adjustment. Keep that
  file when moving between builds on this Mac.

## Install on your iPhone

From the repo root, with the phone unlocked and connected by cable (or already
paired over Wi-Fi):

```bash
bash scripts/install_ios.sh                          # config/dev.json
bash scripts/install_ios.sh --config config/staging.json
bash scripts/install_ios.sh --device "My iPhone"     # skip the choice
```

The script:

1. Stops if the worktree has changes. Commit or discard them first, so the
   build matches a commit.
2. Prints the version, build number and config file.
3. Builds with `flutter build ios --release` and the config file, signed with the
   personal team from `ios/Flutter/Signing.xcconfig`.
4. Lists the paired iPhones (simulators are skipped). With several, it asks which
   one. It needs a terminal to install.
5. Installs with `xcrun devicectl device install app`.

The symbols for each build go to `~/sidequest-symbols/<version>-<build>`,
outside the repo. Keep them for every build you install: they turn an obfuscated
crash trace back into readable names. Never commit them.

### Dry run (no signing, no install)

```bash
bash scripts/install_ios.sh --no-codesign
```

This builds without signing and stops. It needs no signing material, so it runs
on any Mac with Flutter and Xcode, and it is what CI and reviewers can use.

### Config files

Flutter fails if a `--dart-define-from-file` file is missing, so a build never
silently uses sample data for a real environment. Copy the `.example` file
first for staging or production.

## First-time setup (once)

1. Xcode > Settings > Accounts > `+` > Apple ID. Sign in with your Apple ID. Xcode
   creates a personal team.
2. Find the team ID: select the team in that window. It is a ten-character ID.
3. Copy the example and fill it in. The file is git-ignored:

   ```bash
   cp ios/Flutter/Signing.xcconfig.example ios/Flutter/Signing.xcconfig
   ```

   Set `DEVELOPMENT_TEAM` to the team ID. Keep
   `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = NO`.
4. On the iPhone, turn on Developer Mode (Settings > Privacy & Security >
   Developer Mode) and restart when asked. Connect the phone once and trust this
   Mac.
5. Open `ios/Runner.xcworkspace`, select the Runner target, Signing & Capabilities,
   and check "Automatically manage signing" is on with your team. Xcode creates
   the provisioning profile itself; it is never stored in the repo.
6. Run `bash scripts/install_ios.sh`. The first time, iOS blocks the app until you
   trust the developer: on the iPhone go to Settings > General > VPN & Device
   Management, open your Apple ID under "Developer App", and tap Trust.

Status: the first install on a phone has not been run yet. It is recorded as
unverified until it is done (#111).

## Reinstall every 7 days

A free personal team's profile expires after 7 days, and the app then stops
opening. Run `bash scripts/install_ios.sh` again to reinstall. Each run builds
a new build number, so iOS accepts it over the installed build. Whether the app's
local data survives a reinstall is not verified yet (#111).

## When signing fails

- **`DEVELOPMENT_TEAM` is invalid or still the example**: set the ten-character
  personal team ID in `ios/Flutter/Signing.xcconfig`.
- **`Signing.xcconfig is missing`**: copy the example (step 3 above).
- **"No Account for Team" or "No profiles for ..."**: the Apple ID is not signed
  in to Xcode. Xcode > Settings > Accounts, then sign in again. Open the Runner
  target once in Xcode to let it create the profile.
- **Entitlements or capabilities errors** (Push Notifications, App Attest,
  "Provisioning profile doesn't support ..."): keep
  `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = NO`. A free team cannot sign those
  capabilities. Both are for a paid team (see TestFlight below).
- **"Unable to install" or the device is not listed**: unlock the phone, check
  the cable, and check Developer Mode. Over Wi-Fi, pair it first in Xcode >
  Window > Devices and Simulators. Run `xcrun devicectl list devices` to see what
  this Mac can reach.
- **"Untrusted Developer" on the phone**: trust the profile (first-time step 6).
- **Free-team limits**: Apple caps how many App IDs and apps a free team can
  sign. If Xcode reports a limit, remove an old app or wait; the exact limit is
  not verified here.

If the same error repeats after these steps, check Xcode's Report navigator
(Cmd+9) for the full signing log. Do not paste certificates or profiles into an
issue.

## Capabilities and entitlements

`ios/Flutter/Capabilities.xcconfig` (tracked) sets `CODE_SIGN_ENTITLEMENTS` from
the team flag. With `NO` there is no entitlements file. With `YES` it is
`ios/Runner/Runner.entitlements`. Check the result without signing:

```bash
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release \
  -showBuildSettings | grep CODE_SIGN_ENTITLEMENTS
```

Push Notifications and App Attest can't be signed on a free team. The flag is
`YES` only for a paid team, and a build with the entitlements is expected to fail
to sign on a free team (not verified; no paid team here).

## Moving to TestFlight later

When you join the Apple Developer Program (#106), TestFlight replaces the
reinstall every 7 days:

1. Set `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = YES` in
   `ios/Flutter/Signing.xcconfig` if the app needs Push or App Attest.
2. Create the app in App Store Connect with bundle ID `com.lucaas.sidequest`.
3. Archive in Xcode (or add an upload step to the script) and upload the build.
   The build number must still be greater than the last one uploaded, so the
   date-based number keeps working.
4. Add testers in TestFlight. Builds expire after 90 days there, not 7.

Keep the App Store Connect key and any API key out of the repo, as for signing
material above.

## Permissions and export compliance

- `ITSAppUsesNonExemptEncryption` is `false` in `ios/Runner/Info.plist`. The app
  uses only HTTPS through the platform, which is exempt.
- Permission strings: the app uses no location, notification, camera or photo
  API yet. Add each string to `Info.plist` in the same change that adds the
  API (location with #92, notifications with #98). Without it iOS closes the app
  when the permission is requested.
- Deployment target: iOS 15.0 (`IPHONEOS_DEPLOYMENT_TARGET`).

## Check before installing

- `flutter test` and `bash factory/checks.sh` pass with no signing material.
- `bash scripts/install_ios.sh --no-codesign` builds on this Mac.
- `git status` is clean after the build: `ios/Flutter/Signing.xcconfig`,
  `config/staging.json` and `config/production.json` are ignored.
- `gitleaks` finds nothing in the tracked files (CI runs it; see `docs/SECRETS.md`).
