import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Holds the app in a centred phone-width column. On windows wider than
/// [AppSpacing.columnMaxWidth] the rest is a neutral surface. Narrower
/// windows are filled as is.
class PhoneColumn extends StatelessWidget {
  const PhoneColumn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.desktopSurface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth < AppSpacing.columnMaxWidth
              ? constraints.maxWidth
              : AppSpacing.columnMaxWidth;
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: child,
            ),
          );
        },
      ),
    );
  }
}
