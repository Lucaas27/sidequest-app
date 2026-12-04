/// Build-time Maps configuration. The key comes only from
/// `--dart-define=MAPS_API_KEY=...`; it is never read, shown or logged here.
abstract final class MapsConfig {
  static const String _key = String.fromEnvironment('MAPS_API_KEY');

  /// True only when a key was supplied at build time.
  static const bool hasKey = _key != '';
}
