# Release builds (iPhone, personal team)

Sidequest installs on an iPhone from this Mac with a free personal team (#106).
No Apple Developer Program, App Store Connect key or CI signing secret is used.
Nothing in this guide puts a certificate, provisioning profile, password or API
key in the repo.

Installing is always started by you. Nothing runs `scripts/install_ios.sh`
automatically: no hook, CI job or schedule.

CI does run an unsigned iOS build (`flutter build ios --debug --no-codesign`)
with no keys, to catch build breaks. It never signs or installs. Signing and
installing on the phone stay manual on the owner's Mac.

## Build environments

Each environment is one JSON file passed with `--dart-define-from-file`. The keys
are `ACTIVITY_SOURCE`, `API_BASE_URL`, `SUPABASE_URL`,
`SUPABASE_PUBLISHABLE_KEY` and `PRIVACY_POLICY_URL`. The map is MapLibre with free OpenFreeMap tiles and
needs no key.

| File | Tracked | Use |
|---|---|---|
| `config/dev.json` | yes (sample data, no key) | Local builds (the script's default) |
| `config/staging.json` | no, copy `staging.json.example` | Staging builds |
| `config/production.json` | no, copy `production.json.example` | Production builds |

`PRIVACY_POLICY_URL` is the address of the public privacy page (see
`docs/setup/PRIVACY_PAGE.md`). It must start with `https://`. Leave it empty and
the Profile screen has no 'Privacy policy' row. Set it in `staging.json` and
`production.json` before a store release.

Without a file the app runs on sample data. `ACTIVITY_SOURCE` accepts `sample`
or `api`; any other value stops the app at startup. In `api` mode,
`API_BASE_URL` must be an HTTPS origin (host and optional port, no path,
credentials, query or fragment). A missing or invalid URL shows an error on
launch; API failures never fall back to sample data. Previously fetched API
results may be shown with an offline notice.

There is no map key to set. The map's credit line (OpenFreeMap and
OpenStreetMap) must stay visible in every build. Never commit a real key or URL.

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
   The example's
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

## First-time iPhone setup

Use Terminal on your Mac for every command below. These steps start with a clean
checkout of this repository; they use the tracked `config/dev.json` and its sample
data. Install Flutter and Xcode first, and open Xcode once to finish its setup.

1. **Open the repository and check the tools.** In Terminal, change to your
   checkout (replace the example path with your actual folder), then check Flutter
   and Xcode:

   ```bash
   cd /path/to/sidequest-app
   flutter doctor -v
   git status
   ```

   `cd` makes the repository the working folder; run the remaining commands from
   there. `flutter doctor -v` reports missing tools or setup steps: resolve any
   Flutter or Xcode issues it reports before continuing. `git status` shows
   whether the checkout is clean. The install script refuses tracked or untracked
   changes, so commit or safely set aside your own work first; do not discard work
   you need.

2. **Try an unsigned build.** In Terminal at the repository root, run:

   ```bash
   bash scripts/install_ios.sh --no-codesign
   ```

   This checks that the release app builds without an Apple signing identity. A
   warning that building for a device with code signing disabled requires manual
   signing before deployment is expected. On success Flutter reports a build and
   the script ends with `Dry run done: built without signing. Nothing was installed.`
   This builds only; it does not install an app on the phone. The script saves
   debugging symbols outside the repository in `~/sidequest-symbols`; keep them
   for interpreting crash reports.

3. **Set up your free Apple ID and local signing settings.** Signing identifies
   you to the iPhone and lets Xcode create a provisioning profile for it. In
   Xcode, open Settings > Accounts, press `+`, and sign in with your Apple ID.
   Select your Personal Team to find its ten-character Team ID. If it is not
   shown, use Xcode's account settings to manage certificates and create an Apple
   Development certificate if needed. In Keychain Access, find that certificate;
   the ten characters in parentheses after `Apple Development: ...` are the Team
   ID. Use the ID, not the certificate or private key, in the next step.

   In Terminal at the repository root, create the local file only if it does not
   already exist:

   ```bash
   if [ ! -e ios/Flutter/Signing.xcconfig ]; then
     cp ios/Flutter/Signing.xcconfig.example ios/Flutter/Signing.xcconfig
   else
     echo "Signing.xcconfig already exists; leaving it unchanged."
   fi
   ```

   Open `ios/Flutter/Signing.xcconfig` in a text editor. Replace the placeholder
   for `DEVELOPMENT_TEAM` with your ten-character Team ID; it tells Xcode which
   team signs the app. Keep `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = NO`:
   this disables the paid-team Push Notifications and App Attest entitlements
   for a free personal team. The local file is ignored by Git; do not commit it,
   your team ID, certificates, or profiles.

4. **Check Xcode signing and enable Developer Mode.** From Terminal at the
   repository root, open the workspace (the workspace includes Flutter's iOS
   dependencies):

   ```bash
   open ios/Runner.xcworkspace
   ```

   Select the Runner project and Runner target, then Signing & Capabilities.
   Check that Automatically manage signing is enabled and select your Personal
   Team so Xcode can create the profile. On the iPhone, enable Settings > Privacy
   & Security > Developer Mode, restart when prompted, and confirm after restart.
   If Developer Mode is not visible, connect the phone to Xcode first.

   Selecting a team can change the tracked `ios/Runner.xcodeproj/project.pbxproj`.
   In Terminal at the repository root, inspect changes and the effective team:

   ```bash
   git diff -- ios/Runner.xcodeproj/project.pbxproj
   xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release -showBuildSettings | grep DEVELOPMENT_TEAM
   git status
   ```

   The diff shows what Xcode changed; the build settings should show your Team ID,
   and status shows changes the script would reject. Remove only unwanted personal
   signing edits from the project file using your editor or selective patching;
   preserve unrelated edits and safely commit or set them aside before running the
   script. Never commit personal team settings or discard unrelated work.

5. **Connect and install.** Connect the iPhone to the Mac, unlock it, and accept
   the prompts to trust the Mac on the phone and the device on the Mac. In Terminal
   at the repository root, list devices the Mac can see:

   ```bash
   xcrun devicectl list devices
   ```

   Look for your paired iPhone. Then, in the same Terminal window, run:

   ```bash
   bash scripts/install_ios.sh
   ```

   The script builds and signs a release using your local team, then installs it.
   If several paired iPhones are found, choose yours at the prompt. It reports
   `Installed` with the version and build number when installation succeeds.
   If the phone says **Untrusted Developer**, open Settings > General > VPN &
   Device Management, select the developer under Developer App, and tap Trust or
   Allow & Restart, depending on your iOS version; follow the prompts. Open
   Sidequest on the phone. Once installed, it runs without the Mac connected or
   a Flutter server running.

## Everyday updates

A merge to `main` changes the repository, not the app already on your phone. You
can batch changes and reinstall when you want the latest version. A free personal
team's signing normally expires after seven days, so reinstall when it expires
or before then. Do not delete the app to update it: the script installs over it.
Whether local data survives reinstalling remains unverified (#111).

On your Mac, open Terminal at the repository root. First run `git status` to
check that the checkout is clean and safely commit or set aside any work. Then:

```bash
git switch main
git pull --ff-only
bash scripts/install_ios.sh
```

The first command selects the main branch; the second brings it up to date only
if it can do so without a merge. The last builds and installs the current app on
your connected, unlocked, trusted iPhone. If the pull cannot fast-forward, do
not force it: inspect your local commits and resolve them before retrying.

## Common problems

- **Worktree has changes**: run `git status` at the repository root, inspect the
  changes, and commit or safely set aside work you need before retrying.
- **Signing file missing, invalid team, or placeholder**: follow step 3, preserving
  any existing local file, and check the ten-character ID.
- **No account or provisioning profile for the team**: sign in again in Xcode
  Settings > Accounts and check automatic signing and the team in step 4.
- **Entitlements or capabilities error**: keep
  `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = NO` for a free team.
- **Device not listed or unable to install**: unlock it, check the cable and trust
  prompts, and check Developer Mode. For Wi-Fi, pair first in Xcode > Window >
  Devices and Simulators. Run the device list command in step 5 again.
- **Untrusted Developer**: follow the VPN & Device Management instructions in
  step 5.
- **Free-team limit**: Xcode may report a limit on signed apps or App IDs. Review
  old apps or wait; do not delete Sidequest as a first troubleshooting step.

For a repeated signing error, inspect Xcode's Report navigator (Cmd+9). Do not
share certificates, private keys, profiles, or personal team settings in an issue.

## Reported evidence

The owner reported a successful unsigned release build on 8 Dec 2026 (39.3 MB,
build `20261208180313`) and a successful iPhone install after trusting the
developer. Other device checks in #111 have not been established by this report.

### Other build options

From the repository root, `bash scripts/install_ios.sh --config config/staging.json`
uses a prepared staging configuration, and `bash scripts/install_ios.sh --device
"My iPhone"` selects a named device. Copy the relevant `.example` configuration
first: Flutter fails when the requested file is missing. The script uses an
interactive terminal for installation and skips simulators.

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
to sign on a free team (not verified; no paid team here). Weekend alerts and
their toggle stay hidden on free-team builds; see the Proposed plan in
[proposals/WEEKEND_ALERTS_PUSH.md](proposals/WEEKEND_ALERTS_PUSH.md).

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
