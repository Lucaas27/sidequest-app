import 'package:material_ui/material_ui.dart';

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

  /// Note under an activity (or a list) that comes from the phone's own copy.
  /// [at] is when the copy was fetched, when known.
  static String savedEarlier(BuildContext context, DateTime? at) {
    if (at == null) return 'Saved earlier. Details may be out of date.';
    final local = at.toLocal();
    final l10n = MaterialLocalizations.of(context);
    final day = l10n.formatShortDate(local);
    final time = l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    return 'Saved earlier, on $day at $time. Details may be out of date.';
  }

  /// Shown when the host's site cannot be opened.
  static const hostSiteNeedsConnection =
      "Opening the host's site needs a connection.";
}
