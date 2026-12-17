/// Plain words for a missing or slow connection, shared by every screen so the
/// same problem is always described the same way.
abstract final class ConnectionWording {
  /// Note above old results. [when] is a readable time, or null when the
  /// time is not known.
  static String staleResults(String? when) => when == null
      ? 'Showing results saved earlier. They may be out of date.'
      : 'Showing results from $when. They may be out of date.';

  static const tryAgain = 'Try again';

  /// A short line for a step that needs the internet (signing in).
  static const noConnection =
      'No connection. Check your internet and try again.';

  /// Delete my data needs the server to confirm, so it cannot run offline.
  static const deleteNeedsConnection =
      'Deleting your account needs a connection, so nothing was removed. '
      'Your account and data are unchanged. Check your internet and try again.';

  /// Quiet line on the Saved tab while changes wait to be sent.
  static const waitingToSync = 'Changes will sync when you are back online.';
}
