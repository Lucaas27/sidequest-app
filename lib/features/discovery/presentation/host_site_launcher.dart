import 'package:url_launcher/url_launcher.dart' as launcher;

/// Opens a link outside the app. Wrapped so tests can fake it.
abstract class HostSiteLauncher {
  Future<bool> openExternal(Uri uri);
}

class UrlLauncherHostSiteLauncher implements HostSiteLauncher {
  const UrlLauncherHostSiteLauncher();

  @override
  Future<bool> openExternal(Uri uri) =>
      launcher.launchUrl(uri, mode: launcher.LaunchMode.externalApplication);
}
