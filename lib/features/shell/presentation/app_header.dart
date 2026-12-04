import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import 'loop_mark.dart';

/// Loop mark, wordmark and motto shown above every tab.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageMargin,
          vertical: AppSpacing.x2,
        ),
        child: Row(
          children: [
            const LoopMark(size: 36),
            const SizedBox(width: AppSpacing.x2),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sidequest', style: theme.textTheme.titleLarge),
                Text(
                  'Go Off Script.',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
