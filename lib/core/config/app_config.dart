/// Where the activities come from. Only sample data exists until the API
/// (#84) lands; the other values are rejected at startup, not ignored.
enum ActivitySource {
  sample;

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
  const AppConfig({required this.activitySource, this.apiBaseUrl = ''});

  final ActivitySource activitySource;

  /// Base URL of the activities API. Unused until the API source exists.
  final String apiBaseUrl;

  factory AppConfig.fromEnvironment() => AppConfig(
    activitySource: ActivitySource.parse(
      const String.fromEnvironment('ACTIVITY_SOURCE'),
    ),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
  );
}
