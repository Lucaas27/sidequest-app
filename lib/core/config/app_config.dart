/// Where the activities come from. Unknown values are rejected at startup.
enum ActivitySource {
  sample,
  api;

  /// Parses `ACTIVITY_SOURCE`. Empty means the default, sample.
  static ActivitySource parse(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return ActivitySource.sample;
    for (final source in ActivitySource.values) {
      if (source.name == value) return source;
    }
    throw ArgumentError.value(
      raw,
      'ACTIVITY_SOURCE',
      'must be one of: ${ActivitySource.values.map((s) => s.name).join(', ')}',
    );
  }
}

/// Build-time settings from `--dart-define-from-file=config/<env>.json`.
/// Without a file every value is its default, which runs on sample data.
///
/// `MAPS_API_KEY` is read where it is used (`map_surface.dart`), not here.
class AppConfig {
  const AppConfig({
    required this.activitySource,
    this.apiBaseUrl = '',
    this.supabaseUrl = '',
    this.supabasePublishableKey = '',
  });

  final ActivitySource activitySource;

  /// Base URL of the activities API. Used by the API source.
  final String apiBaseUrl;

  /// Supabase project address and publishable key. Both empty means no
  /// accounts.
  final String supabaseUrl;
  final String supabasePublishableKey;

  /// Accounts are available only when both Supabase settings are set.
  bool get authAvailable =>
      supabaseUrl.trim().isNotEmpty && supabasePublishableKey.trim().isNotEmpty;

  /// Returns a user-facing explanation when API mode cannot be used.
  String? get configurationError {
    if (activitySource != ActivitySource.api) return null;
    final raw = apiBaseUrl.trim();
    final uri = Uri.tryParse(raw);
    if (raw.isEmpty ||
        raw != apiBaseUrl ||
        uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      return 'Set API_BASE_URL to your backend’s HTTPS base URL in the build config (for example, https://your-backend.example). Rebuild the app after changing it.';
    }
    return null;
  }

  factory AppConfig.fromEnvironment() => AppConfig(
    activitySource: ActivitySource.parse(
      const String.fromEnvironment('ACTIVITY_SOURCE'),
    ),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    ),
  );
}
