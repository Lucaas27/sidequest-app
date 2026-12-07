# Release builds (iPhone, personal team)

Sidequest installs on an iPhone from Xcode on this Mac with a free personal team
(#106). No Apple Developer Program, App Store Connect key or CI signing secret is
used. Nothing in this guide puts a certificate, provisioning profile, password or
API key in the repo.

## Build environments

Each environment is one JSON file passed with `--dart-define-from-file`. The keys
are `ACTIVITY_SOURCE`, `API_BASE_URL` and `MAPS_API_KEY`.

| File | Tracked | Use |
|---|---|---|
| `config/dev.json` | yes (sample data, no key) | Local builds |
| `config/staging.json` | no, copy `staging.json.example` | Staging builds |
| `config/production.json` | no, copy `production.json.example` | Production builds |

Without a file the app runs on sample data. `ACTIVITY_SOURCE` accepts only
`sample` until the API exists; any other value stops the app at startup.
`MAPS_API_KEY` empty draws the fallback map (see `docs/MAPS_API_KEY.md`).

## Version and build number

- `pubspec.yaml` `version:` is the marketing version (`0.1.0`).
- The build number is passed at build time with `--build-number` and must
  increase on every build you install. Use the next integer each time; never
  reuse one. Without the flag, the number after `+` in `pubspec.yaml` is used.

## Build a release locally

From the repo root, with Flutter 3.50.1 (stable) and a connected or unconnected
Mac:

```bash
BUILD=2   # the next build number; it only goes up
flutter pub get
SYMBOLS="$HOME/sidequest-symbols/0.1.0-$BUILD"   # outside the repo
mkdir -p "$SYMBOLS"
flutter build ios --release --no-codesign \
  --obfuscate --split-debug-info="$SYMBOLS" \
  --dart-define-from-file=config/dev.json \
  --build-number="$BUILD"
```

- `--no-codesign` builds without signing, for checks on this Mac. To install on
  a phone, open `ios/Runner.xcworkspace` in Xcode and run the Runner scheme on the
  device (the signed build; see the personal team below).
- `--obfuscate --split-debug-info` hides Dart symbols. Keep the symbols
  directory outside the repo and keep it for every build you install: it is what
  turns an obfuscated crash trace back into readable names. Never commit it.
- Use `config/staging.json` or `config/production.json` for those builds. Flutter
  fails if the file is missing, so a build never silently uses sample data for
  a real environment.

## Set up the personal team in Xcode (once)

1. Xcode > Settings > Accounts > `+` > Apple ID. Sign in with your Apple ID. Xcode
   creates a personal team.
2. Find the team ID: select the team in that window. It is a ten-character ID.
3. Copy the example and fill it in. The file is git-ignored:

   ```bash
   cp ios/Flutter/Signing.xcconfig.example ios/Flutter/Signing.xcconfig
   ```

   Set `DEVELOPMENT_TEAM` to the team ID. Keep
   `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = NO`.
4. Enable Developer Mode on the iPhone (Settings > Privacy & Security), connect it
   once, and trust the Mac.
5. Open `ios/Runner.xcworkspace`, select the Runner target, Signing & Capabilities,
   and check "Automatically manage signing" is on with your team. Xcode creates
   the provisioning profile itself; it is never stored in the repo.

### Limits of a free team

- The app stops opening after 7 days. Reinstall it with the install script (#109).
- Push Notifications and App Attest can't be signed. Their entitlements are
  added only when `SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = YES`, which needs a
  paid team (TestFlight, see #106). Leave it `NO` on a free team: a build with the
  entitlements is expected to fail to sign (not verified; no paid team here).

## Capabilities and entitlements

`ios/Flutter/Capabilities.xcconfig` (tracked) sets `CODE_SIGN_ENTITLEMENTS` from
the team flag. With `NO` there is no entitlements file. With `YES` it is
`ios/Runner/Runner.entitlements`. Check the result without signing:

```bash
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release \
  -showBuildSettings | grep CODE_SIGN_ENTITLEMENTS
```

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
- `git status` is clean after the build: `ios/Flutter/Signing.xcconfig`,
  `config/staging.json` and `config/production.json` are ignored.
- `gitleaks` finds nothing in the tracked files (CI runs it; see `docs/SECRETS.md`).
