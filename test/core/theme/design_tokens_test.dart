import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_radii.dart';
import 'package:sidequest/core/theme/app_spacing.dart';
import 'package:sidequest/core/theme/app_theme.dart';

void main() {
  final design = File('DESIGN.md').readAsStringSync();

  Color docColor(String token) {
    final row = RegExp('\\| `$token`[^|]*\\| `#([0-9A-Fa-f]{6})`');
    final hex = row.firstMatch(design)!.group(1)!;
    return Color(int.parse('FF$hex', radix: 16));
  }

  double docRadius(String token) {
    final row = RegExp('\\| $token \\| (\\d+) px');
    return double.parse(row.firstMatch(design)!.group(1)!);
  }

  test('colour scheme matches the DESIGN.md light table', () {
    final scheme = AppTheme.light().colorScheme;
    expect(scheme.primary, docColor('primary'));
    expect(scheme.primaryContainer, docColor('primary-container'));
    expect(scheme.secondary, docColor('secondary'));
    expect(scheme.secondaryContainer, docColor('secondary-container'));
    expect(scheme.tertiary, docColor('tertiary'));
    expect(scheme.surface, docColor('background'));
    expect(scheme.surfaceContainerLowest, docColor('surface-container-lowest'));
    expect(scheme.surfaceContainerLow, docColor('surface-container-low'));
    expect(scheme.surfaceContainer, docColor('surface-container'));
    expect(scheme.onSurface, docColor('on-surface'));
    expect(scheme.onSurfaceVariant, docColor('on-surface-variant'));
    expect(scheme.outline, docColor('outline'));
    expect(scheme.outlineVariant, docColor('outline-variant'));
    expect(scheme.error, docColor('error'));
    expect(AppTheme.light().scaffoldBackgroundColor, docColor('background'));
  });

  test('hex values from the spec', () {
    final scheme = AppTheme.light().colorScheme;
    expect(scheme.primary, const Color(0xFFB6201B));
    expect(scheme.primaryContainer, const Color(0xFFD93B30));
    expect(scheme.secondary, const Color(0xFF006A63));
    expect(scheme.secondaryContainer, const Color(0xFF99EFE5));
    expect(scheme.tertiary, const Color(0xFF006583));
    expect(scheme.surface, const Color(0xFFFFF8F7));
    expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(scheme.surfaceContainerLow, const Color(0xFFFFF0EE));
    expect(scheme.surfaceContainer, const Color(0xFFFFE9E6));
    expect(scheme.onSurface, const Color(0xFF271816));
    expect(scheme.onSurfaceVariant, const Color(0xFF5B403D));
    expect(scheme.outline, const Color(0xFF8F706B));
    expect(scheme.outlineVariant, const Color(0xFFE3BEB9));
    expect(scheme.error, const Color(0xFFBA1A1A));
  });

  test('radii match the DESIGN.md shapes table', () {
    expect(AppRadii.sm, docRadius('sm'));
    expect(AppRadii.standard, docRadius('default'));
    expect(AppRadii.md, docRadius('md'));
    expect(AppRadii.lg, docRadius('lg'));
    expect(AppRadii.xl, docRadius('xl'));
    expect(AppRadii.full, docRadius('full'));
  });

  test('spacing matches DESIGN.md', () {
    expect(
      [
        AppSpacing.x1,
        AppSpacing.x2,
        AppSpacing.x4,
        AppSpacing.x5,
        AppSpacing.x6,
        AppSpacing.x8,
      ],
      [4, 8, 16, 20, 24, 32],
    );
    expect(AppSpacing.pageMargin, 20);
    expect(AppSpacing.cardGap, 20);
    expect(AppSpacing.maxColumnWidth, 430);
  });

  test('text theme matches the DESIGN.md type table', () {
    final theme = AppTheme.light();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'HankenGrotesk');

    void expectStyle(
      TextStyle? style,
      String family,
      double size,
      double line,
      FontWeight weight,
    ) {
      expect(style!.fontFamily, family);
      expect(style.fontSize, size);
      expect(style.height! * style.fontSize!, closeTo(line, 0.001));
      expect(style.fontWeight, weight);
    }

    final t = theme.textTheme;
    expectStyle(t.displayLarge, 'DMSans', 36, 42, FontWeight.w700);
    expectStyle(t.displayMedium, 'DMSans', 28, 34, FontWeight.w700);
    expectStyle(t.headlineLarge, 'DMSans', 24, 30, FontWeight.w700);
    expectStyle(t.headlineMedium, 'DMSans', 20, 26, FontWeight.w700);
    expectStyle(t.titleLarge, 'DMSans', 18, 24, FontWeight.w600);
    expectStyle(t.titleMedium, 'DMSans', 16, 22, FontWeight.w600);
    expectStyle(t.bodyLarge, 'HankenGrotesk', 16, 24, FontWeight.w400);
    expectStyle(t.bodyMedium, 'HankenGrotesk', 14, 20, FontWeight.w400);
    expectStyle(t.bodySmall, 'HankenGrotesk', 12, 16, FontWeight.w400);
    expectStyle(t.labelLarge, 'HankenGrotesk', 14, 20, FontWeight.w600);
    expectStyle(t.labelMedium, 'HankenGrotesk', 12, 16, FontWeight.w600);
    expectStyle(t.labelSmall, 'HankenGrotesk', 11, 14, FontWeight.w600);
  });
}
