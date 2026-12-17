import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../discovery/presentation/host_site_launcher.dart';

/// "Privacy policy" row under "Delete my data". Opens the public page in the
/// browser. The caller shows it only when the build has a policy address.
class PrivacyPolicyRow extends StatelessWidget {
  const PrivacyPolicyRow({
    required this.uri,
    required this.launcher,
    super.key,
  });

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
        const SnackBar(content: Text('Could not open the privacy policy.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        key: const Key('privacyPolicy'),
        onPressed: () => _open(context),
        icon: const Icon(LucideIcons.externalLink, size: 18),
        label: const Text('Privacy policy'),
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(48, 48),
          alignment: Alignment.centerLeft,
        ),
      ),
    );
  }
}
