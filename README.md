# Sidequest

Sidequest is a Flutter app for finding things to do nearby. You pick how much
time you have, what you want to spend and what mood you are in, and the app
shows activities that fit. Each activity links out to the host's own site. The
first launch market is the UK.

## Set up

- Install Flutter 3.50.1 (stable channel).
- Run `flutter pub get`. No env files are needed.
- The backend (a Cloudflare Worker) lives in `backend/` and has its own
  [README](backend/README.md).

## Run the checks

- App and factory tests: `bash factory/checks.sh`
- Or run the four Flutter steps one by one: `flutter pub get`,
  `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`
- Backend: `bash backend/checks.sh`

## More

- [Documentation index](docs/README.md)
- [Install on an iPhone](docs/RELEASE.md)
- [Project status](docs/STATUS.md)
- [Private web preview: one-time setup and opening it on your phone](docs/setup/WEB_PREVIEW.md)
