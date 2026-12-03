import 'dart:ui' show Size;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/discover/presentation/discover_screen.dart';

/// Golden test. Skipped unless run with --dart-define=RUN_GOLDENS=true,
/// so default `flutter test` in CI never compares pixels.
///
/// No baseline is committed. See the PR for how baselines are generated.
const bool _runGoldens = bool.fromEnvironment('RUN_GOLDENS');

Future<void> _loadAppFonts() async {
  final spaceGrotesk = FontLoader('SpaceGrotesk')
    ..addFont(rootBundle.load('assets/fonts/SpaceGrotesk[wght].ttf'));
  final inter = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/Inter[opsz,wght].ttf'));
  await spaceGrotesk.load();
  await inter.load();
}

void main() {
  testWidgets(
    'Discover layout matches the approved baseline',
    (WidgetTester tester) async {
      await _loadAppFonts();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: const DiscoverScreen()),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(DiscoverScreen),
        matchesGoldenFile('goldens/discover_screen.png'),
      );
    },
    skip: !_runGoldens,
  );
}
