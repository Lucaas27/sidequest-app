import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData light() {
    return _theme(
      const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimary,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSurface,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        error: AppColors.error,
        onError: AppColors.onError,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        surfaceContainerLowest: AppColors.surfaceContainerLowest,
        surfaceContainerLow: AppColors.surfaceContainerLow,
        surfaceContainer: AppColors.surfaceContainer,
      ),
      AppColors.background,
    );
  }

  /// The dark variant from the Stitch "Discovery Feed (Dark)" screen.
  static ThemeData dark() {
    return _theme(
      const ColorScheme(
        brightness: Brightness.dark,
        primary: AppDarkColors.primary,
        onPrimary: AppDarkColors.onPrimary,
        primaryContainer: AppDarkColors.primaryContainer,
        onPrimaryContainer: AppDarkColors.onPrimaryContainer,
        secondary: AppDarkColors.secondary,
        onSecondary: AppDarkColors.onSecondary,
        secondaryContainer: AppDarkColors.secondaryContainer,
        onSecondaryContainer: AppDarkColors.onSecondaryContainer,
        tertiary: AppDarkColors.tertiary,
        onTertiary: AppDarkColors.onTertiary,
        error: AppDarkColors.error,
        onError: AppDarkColors.onError,
        surface: AppDarkColors.surface,
        onSurface: AppDarkColors.onSurface,
        onSurfaceVariant: AppDarkColors.onSurfaceVariant,
        outline: AppDarkColors.outline,
        outlineVariant: AppDarkColors.outlineVariant,
        surfaceContainerLowest: AppDarkColors.surfaceContainerLowest,
        surfaceContainerLow: AppDarkColors.surfaceContainerLow,
        surfaceContainer: AppDarkColors.surfaceContainer,
        surfaceContainerHigh: AppDarkColors.surfaceContainerHigh,
        surfaceContainerHighest: AppDarkColors.surfaceContainerHighest,
        inverseSurface: AppDarkColors.inverseSurface,
        onInverseSurface: AppDarkColors.onInverseSurface,
        inversePrimary: AppDarkColors.inversePrimary,
      ),
      AppDarkColors.background,
    );
  }

  static ThemeData _theme(ColorScheme scheme, Color background) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.bodyFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: AppTypography.textTheme,
    );
  }
}
