/// How "Delete my data" ended, for the message the person sees.
enum DeleteDataOutcome {
  /// The account was deleted, the phone was cleared and the person signed out.
  accountDeleted,

  /// Nobody was signed in. Only the phone was cleared.
  deviceCleared,

  /// The server cannot delete accounts yet. Nothing was removed.
  unavailable,

  /// The sign-in ran out, so the server was not asked. Nothing was removed.
  signedOut,

  /// There was no connection. Nothing was removed.
  offline,

  /// The request did not go through. Nothing was removed.
  failed,
}

/// What the Profile screen calls when the person confirms.
typedef DeleteMyData = Future<DeleteDataOutcome> Function({
  required bool signedIn,
});
