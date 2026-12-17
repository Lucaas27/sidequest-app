import 'package:material_ui/material_ui.dart';

/// Words shown when the phone has no connection. One place, so every screen
/// says the same thing.
class ConnectionWording {
  const ConnectionWording._();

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
