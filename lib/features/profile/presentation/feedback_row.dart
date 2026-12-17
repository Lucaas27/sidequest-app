import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/wording/feedback_wording.dart';
import '../../discovery/presentation/host_site_launcher.dart';

/// "Feedback" row. Opens the person's own email app with a draft to the owner.
/// The app sends nothing itself. The caller shows it only when the build has a
/// feedback address.
class FeedbackRow extends StatelessWidget {
  const FeedbackRow({required this.uri, required this.launcher, super.key});

  final Uri uri;
  final HostSiteLauncher launcher;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launcher.openExternal(uri);
    } catch (_) {}
    if (opened) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(FeedbackWording.couldNotOpen)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        key: const Key('feedback'),
        onPressed: () => _open(context),
        icon: const Icon(LucideIcons.mail, size: 18),
        label: const Text(FeedbackWording.rowLabel),
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(48, 48),
          alignment: Alignment.centerLeft,
        ),
      ),
    );
  }
}
