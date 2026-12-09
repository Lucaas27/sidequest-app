# Running the checks by hand

Use this when GitHub Actions can't run (budget used up). Each block is the same
check CI runs. Run them from the repo root, in order. Each must finish with no
error.

## 1. App and backend checks (CI jobs `analyze-and-test` and `backend`)

```bash
flutter pub get
FACTORY_PYTHON=/opt/homebrew/bin/python3.13 bash factory/checks.sh
```

This runs format, analyze, all Flutter tests (including the iPhone-size screenshot
tests), the backend checks (install, typecheck, lint, Worker tests) and the factory
tests. It ends without an error when everything passes. It fails if it leaves any
file changed.

The iPhone-size screenshots are in `build/ios_screens/<device>/`. To open them:

```bash
open build/ios_screens
```

Backend only, if you want it on its own:

```bash
bash backend/checks.sh
```

The backend deploy config check (`node backend/scripts/deploy-config.ts <env> --check`)
needs the Cloudflare account secrets and only matters when deploying, so it isn't
part of the pull request checks.

## 2. Secret scan (CI job `secret-scan`)

Install once: `brew install gitleaks`. Then:

```bash
git fetch origin main
gitleaks git --redact --no-banner --config .gitleaks.toml --log-opts="origin/main..HEAD" .
```

It should print `no leaks found`.

## 3. Optional: iOS Simulator checks (not in CI)

On the Mac, with the simulators installed:

```bash
bash scripts/ios_sim_tests.sh --out ~/Desktop/ios_sim_screens
```

It boots each simulator, runs `integration_test/app_test.dart` with location
granted and denied, and saves screenshots to the folder you give it. This script
has not passed a full run yet, so treat a failure as something to report, not
as proof the app is broken.
