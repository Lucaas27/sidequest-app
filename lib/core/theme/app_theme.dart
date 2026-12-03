import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      // Fallback for any text slot not explicitly mapped in AppTypography.
      fontFamily: 'Inter',
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.cobalt,
        onPrimary: AppColors.surface,
        secondary: AppColors.tangerine,
        onSecondary: AppColors.charcoal,
        error: AppColors.tangerine,
        onError: AppColors.charcoal,
        surface: AppColors.surface,
        onSurface: AppColors.charcoal,
        // The design token is an app background, despite Material's deprecation.
        // ignore: deprecated_member_use
        background: AppColors.offWhite,
        // ignore: deprecated_member_use
        onBackground: AppColors.charcoal,
      ),
      scaffoldBackgroundColor: AppColors.offWhite,
      textTheme: AppTypography.textTheme,
    );
  }
}
