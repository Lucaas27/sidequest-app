# Google Maps on iPhone

Sidequest uses Google Maps on iPhone when a key is configured. Without a key,
the app uses its offline grid map with sample pins; this is the normal path for
sample mode, web preview, tests and CI. A key is a build-time setting, so
reinstall after changing it.

## Before enabling billing

Maps Platform requires a Cloud project with billing enabled. First choose the
Google Cloud project that should own this app's map usage: open
[Google Cloud Console](https://console.cloud.google.com/), use the project
picker at the top, and create a dedicated project if you do not already have
one. A project keeps this app's API settings, usage and costs together.

Check **Billing** in the console and confirm the project is linked to the
intended billing account. Review current Google Maps Platform pricing and the
quotas for Maps SDK for iOS. Before linking billing or making any change that
could incur a charge, ask the project owner to approve it. Do not continue to
enable paid usage without that approval.

After approval, in **Google Maps Platform > APIs & Services > Library**, find
and enable **Maps SDK for iOS** for this selected project. This allows the iOS
app to request map tiles. In **Google Maps Platform > Quotas**, review and set
reasonable request limits where available. In **Billing > Budgets & alerts**,
create a budget with email alerts at useful thresholds. Budgets and alerts help
you notice spend; they do not cap charges. Quotas limit requests but may also
stop maps from loading when reached.

## Create a key restricted to this app

In **Google Maps Platform > APIs & Services > Credentials**, choose **Create
credentials > API key**. Open the new key to edit its restrictions:

1. Under **Application restrictions**, choose **iOS apps** and add the bundle
   identifier `com.lucaas.sidequest`. This limits use to this iOS app.
2. Under **API restrictions**, choose **Restrict key** and allow only **Maps
   SDK for iOS**. This prevents the key from being used with unrelated Google
   APIs.
3. Save the key. Do not paste it into chat, source code or a tracked config
   file. Although an app key is included in the installed app, these
   restrictions reduce where it can be used.

## Save the key locally and reinstall

From the repository root on the Mac used to build the iPhone app, copy the
example into the ignored local settings file:

```bash
cp ios/Flutter/Maps.xcconfig.example ios/Flutter/Maps.xcconfig
open -e ios/Flutter/Maps.xcconfig
```

In the text editor, put the key after `MAPS_API_KEY =`, save, and close the
file. This file is ignored by Git. Do not add the key to `config/dev.json`:
that Dart setting chooses whether Sidequest uses the fallback widget, while the
iOS plugin also needs the key in the native app at startup.

Keep the app in sample mode for this check. Verify `config/dev.json` has
`"ACTIVITY_SOURCE": "sample"` and leave its `MAPS_API_KEY` value empty. Then
connect and unlock the iPhone and run:

```bash
bash scripts/install_ios.sh --config config/dev.json
```

The script builds, signs and installs a fresh app using your local key setting.
Open Map Explorer: real street imagery should appear under the activity pins.
Tap a pin and confirm its activity card opens. If the offline grid remains,
check that the key was saved, the bundle identifier and API restriction match,
Maps SDK for iOS is enabled, billing approval is in place, and quota has not
been reached. Check the app's device logs and Google Cloud metrics for a key or
service error; do not loosen the key restrictions to troubleshoot.

To confirm keyless fallback still works, temporarily move the local key file
out of the way and reinstall the same sample config, then restore the local
file:

```bash
mv ios/Flutter/Maps.xcconfig /tmp/Sidequest-Maps.xcconfig
bash scripts/install_ios.sh --config config/dev.json
mv /tmp/Sidequest-Maps.xcconfig ios/Flutter/Maps.xcconfig
```

The offline grid and pins should appear. Real tile loading, pin interaction,
and the keyless reinstall on a physical iPhone remain owner checks: this setup
needs the owner's Google Cloud billing approval, restricted key and device.

For the normal Apple signing setup, see [iPhone release builds](RELEASE.md).
