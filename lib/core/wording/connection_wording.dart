/// Plain words for "there is no connection", shared by every screen so the
/// same problem is always described the same way.
abstract final class ConnectionWording {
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
