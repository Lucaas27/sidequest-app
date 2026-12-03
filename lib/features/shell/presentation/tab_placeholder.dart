import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';

/// Placeholder body for a shell tab. Real content replaces this later.
class TabPlaceholder extends StatelessWidget {
  const TabPlaceholder({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screenMargin),
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(
          '$title placeholder',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
