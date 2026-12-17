/// Words for a missing or slow connection, shared by every screen.
abstract final class ConnectionWording {
  /// Note above old results. [when] is a readable time, or null when the
  /// time is not known.
  static String staleResults(String? when) => when == null
      ? 'Showing results saved earlier. They may be out of date.'
      : 'Showing results from $when. They may be out of date.';

  static const tryAgain = 'Try again';
}
