# Map key

Map Explorer shows a Google map only when a Maps key is supplied at build time. Without one it draws a fallback map from the design tokens. Tests, CI and the default web preview use the fallback and make no network request.

No key is ever committed. The key never goes in logs, the UI, screenshots, the PR description or this repository's docs.

## Get and restrict a key

1. In Google Cloud Console, create a project and enable the Maps SDK for Android, Maps SDK for iOS and Maps JavaScript API.
2. Create an API key. A client-side key is visible in the shipped app, so restrict it:
   - Android: the package `com.lucaas.sidequest` and the app's SHA-1 fingerprint.
   - iOS: the app's bundle id.
   - Web: the HTTP referrers that serve the app.
   - API restriction: the Maps SDKs above only. Do not reuse the key for other APIs.

## Run with a key

```bash
flutter run --dart-define=MAPS_API_KEY=<your-key>
```

`--dart-define` switches the app to the Google surface. Each platform also needs the key in local, untracked config:

- Android: add `MAPS_API_KEY=<your-key>` to `android/local.properties` (ignored by git), or set a `MAPS_API_KEY` environment or Gradle property. The build injects it into the manifest, and builds with no key use an empty value.
- iOS: create `ios/Flutter/Secrets.xcconfig` (ignored by git) containing `MAPS_API_KEY = <your-key>`. `Debug.xcconfig` and `Release.xcconfig` include it when the file exists.
- Web: `web/index.html` holds no key and no loader. Build, then add the loader to the build output only:

  ```bash
  flutter build web --dart-define=MAPS_API_KEY=<your-key>
  MAPS_API_KEY=<your-key> tool/add_maps_key_to_web_build.sh
  ```

  `build/` is untracked. `flutter run -d web-server` without this step requests no Google URL.

## Location

The my-location button and the user dot on the map are display-only. The app requests no location permission and reads no device location.
