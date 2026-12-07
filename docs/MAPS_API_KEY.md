# Google Maps key (Map Explorer)

The key is never committed. With no key, Map Explorer draws a fallback map
(grid, price pins from the activity coordinates). The web preview, tests and CI
use that path.

- **Dart side:** pass `--dart-define=MAPS_API_KEY=<key>`. An empty value keeps the
  fallback.
- **Android:** the manifest reads `MAPS_API_KEY` from the environment or from
  `~/.gradle/gradle.properties` (`MAPS_API_KEY=...`). Both are outside the repo.
- **iOS and web:** not wired. They need native setup (`GMSServices.provideAPIKey`,
  the Maps JavaScript script in `web/index.html`) with a key from untracked
  config. Do not pass the define for those targets until that is done.

Real Google tiles have not been verified by the factory. That needs a key and an
Android device or emulator.
