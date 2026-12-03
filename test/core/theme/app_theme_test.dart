import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_colors.dart';
import 'package:sidequest/core/theme/app_radii.dart';
import 'package:sidequest/core/theme/app_spacing.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/core/theme/app_typography.dart';

void main() {
  group('AppColors', () {
    test('matches the design palette', () {
      expect(AppColors.cobalt.toARGB32(), 0xFF3548EB);
      expect(AppColors.tangerine.toARGB32(), 0xFFFF7846);
      expect(AppColors.charcoal.toARGB32(), 0xFF222222);
      expect(AppColors.offWhite.toARGB32(), 0xFFF4F1E9);
      expect(AppColors.surface.toARGB32(), 0xFFFFFFFF);
    });
  });

  group('AppTypography', () {
    test('matches the design type scale', () {
      _expectStyle(
        AppTypography.textTheme.displayLarge!,
        fontFamily: 'SpaceGrotesk',
        fontSize: 44,
        lineHeight: 44,
        weight: FontWeight.w700,
      );
      _expectStyle(
        AppTypography.textTheme.titleLarge!,
        fontFamily: 'SpaceGrotesk',
        fontSize: 30,
        lineHeight: 34,
        weight: FontWeight.w700,
      );
      _expectStyle(
        AppTypography.textTheme.headlineSmall!,
        fontFamily: 'SpaceGrotesk',
        fontSize: 22,
        lineHeight: 26,
        weight: FontWeight.w700,
      );
      _expectStyle(
        AppTypography.textTheme.bodyLarge!,
        fontFamily: 'Inter',
        fontSize: 16,
        lineHeight: 24,
        weight: FontWeight.w400,
      );
      _expectStyle(
        AppTypography.textTheme.bodyMedium!,
        fontFamily: 'Inter',
        fontSize: 16,
        lineHeight: 24,
        weight: FontWeight.w600,
      );
      _expectStyle(
        AppTypography.textTheme.labelLarge!,
        fontFamily: 'Inter',
        fontSize: 14,
        lineHeight: 20,
        weight: FontWeight.w500,
      );
      _expectStyle(
        AppTypography.textTheme.bodySmall!,
        fontFamily: 'Inter',
        fontSize: 12,
        lineHeight: 16,
        weight: FontWeight.w500,
      );
    });
  });

  group('AppSpacing', () {
    test('matches the design spacing scale', () {
      expect(AppSpacing.x1, 4);
      expect(AppSpacing.x2, 8);
      expect(AppSpacing.x3, 12);
      expect(AppSpacing.x4, 16);
      expect(AppSpacing.x6, 24);
      expect(AppSpacing.x8, 32);
      expect(AppSpacing.x12, 48);
      expect(AppSpacing.x16, 64);
      expect(AppSpacing.screenMargin, 20);
      expect(AppSpacing.cardPaddingMin, 16);
      expect(AppSpacing.cardPaddingMax, 20);
    });
  });

  group('AppRadii', () {
    test('matches the design corner radii', () {
      expect(AppRadii.sharp, 0);
      expect(AppRadii.pill, 999);
      expect(AppRadii.control, 14);
    });
  });

  test('light theme uses the explicit design colours', () {
    final theme = AppTheme.light();

    expect(theme.colorScheme.primary, AppColors.cobalt);
    expect(theme.colorScheme.secondary, AppColors.tangerine);
    expect(theme.scaffoldBackgroundColor, AppColors.offWhite);
    // ignore: deprecated_member_use
    expect(theme.colorScheme.background, AppColors.offWhite);
    expect(theme.colorScheme.surface, AppColors.surface);
    // ThemeData merges the supplied text theme over Material defaults, so
    // compare the mapped slots rather than object equality.
    expect(theme.textTheme.displayLarge?.fontFamily, 'SpaceGrotesk');
    expect(theme.textTheme.bodyLarge?.fontFamily, 'Inter');
    // Unmapped slots fall back to Inter, never the platform default font.
    expect(theme.textTheme.labelMedium?.fontFamily, 'Inter');
    expect(theme.useMaterial3, isTrue);
  });
}

void _expectStyle(
  TextStyle style, {
  required String fontFamily,
  required double fontSize,
  required double lineHeight,
  required FontWeight weight,
}) {
  expect(style.fontFamily, fontFamily);
  expect(style.fontSize, fontSize);
  expect(style.height, lineHeight / fontSize);
  expect(style.fontWeight, weight);
}
