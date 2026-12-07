import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';
import 'package:sidequest/main.dart';

void main() {
  final design = File('DESIGN.md').readAsStringSync();
  final start = design.indexOf('## Colour (dark)');
  final darkSection = design.substring(
    start,
    design.indexOf('\n## ', start + 1),
  );

  Color docColor(String token) {
    final row = RegExp('\\| `$token`[^|]*\\| `#([0-9A-Fa-f]{6})`');
    final hex = row.firstMatch(darkSection)!.group(1)!;
    return Color(int.parse('FF$hex', radix: 16));
  }

  test('DESIGN.md has a dark colour section', () {
    expect(start, isNonNegative);
  });

  test('dark colour scheme matches the DESIGN.md dark table', () {
    final theme = AppTheme.dark();
    final scheme = theme.colorScheme;
    expect(scheme.brightness, Brightness.dark);
    expect(scheme.primary, docColor('primary'));
    expect(scheme.onPrimary, docColor('on-primary'));
    expect(scheme.primaryContainer, docColor('primary-container'));
    expect(scheme.secondary, docColor('secondary'));
    expect(scheme.secondaryContainer, docColor('secondary-container'));
    expect(scheme.onSecondaryContainer, docColor('on-secondary-container'));
    expect(scheme.tertiary, docColor('tertiary'));
    expect(scheme.surface, docColor('background'));
    expect(scheme.surfaceContainerLow, docColor('surface-container-low'));
    expect(scheme.surfaceContainer, docColor('surface-container'));
    expect(scheme.surfaceContainerHigh, docColor('surface-container-high'));
    expect(
      scheme.surfaceContainerHighest,
      docColor('surface-container-highest'),
    );
    expect(scheme.onSurface, docColor('on-surface'));
    expect(scheme.onSurfaceVariant, docColor('on-surface-variant'));
    expect(scheme.outline, docColor('outline'));
    expect(scheme.outlineVariant, docColor('outline-variant'));
    expect(scheme.inverseSurface, docColor('inverse-surface'));
    expect(scheme.onInverseSurface, docColor('inverse-on-surface'));
    expect(scheme.error, docColor('error'));
    expect(theme.scaffoldBackgroundColor, docColor('background'));
  });

  test('dark cards use surface-container-low, as on the Stitch screen', () {
    expect(
      AppTheme.dark().colorScheme.surfaceContainerLowest,
      const Color(0xFF271816),
    );
  });

  test('hex values from the Stitch dark screen', () {
    final scheme = AppTheme.dark().colorScheme;
    expect(scheme.surface, const Color(0xFF1E100E));
    expect(scheme.surfaceContainer, const Color(0xFF2B1C1A));
    expect(scheme.primary, const Color(0xFFFFB4AA));
    expect(scheme.secondary, const Color(0xFF80D5CB));
    expect(scheme.onSurface, const Color(0xFFF9DCD8));
  });

  test('dark theme keeps the type scale', () {
    final dark = AppTheme.dark().textTheme;
    final light = AppTheme.light().textTheme;
    expect(dark.bodyMedium?.fontFamily, light.bodyMedium?.fontFamily);
    expect(dark.displayMedium?.fontSize, light.displayMedium?.fontSize);
    expect(dark.bodyMedium?.color, AppTheme.dark().colorScheme.onSurface);
  });

  Future<ThemeData> pumpWithBrightness(
    WidgetTester tester,
    Brightness brightness,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const SidequestApp());
    await tester.pumpAndSettle();
    return Theme.of(tester.element(find.byType(AppShell)));
  }

  testWidgets('app uses the dark theme when the system is dark', (
    tester,
  ) async {
    final theme = await pumpWithBrightness(tester, Brightness.dark);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.surface, const Color(0xFF1E100E));
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor ??
          theme.scaffoldBackgroundColor,
      const Color(0xFF1E100E),
    );
  });

  testWidgets('app uses the light theme when the system is light', (
    tester,
  ) async {
    final theme = await pumpWithBrightness(tester, Brightness.light);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.surface, const Color(0xFFFFF8F7));
  });
}
