import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/profile/application/onboarding_controller.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

/// Waits a moment. pumpAndSettle can't be used: the hidden feed behind the
/// welcome page keeps a spinner running.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _launch(
  WidgetTester tester, {
  Size size = const Size(375, 667),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: const AppShell(showLocationRationale: true),
    ),
  );
  await _settle(tester);
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('first launch shows the welcome before the location question', (
    tester,
  ) async {
    await _launch(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    expect(find.text('Welcome to Sidequest'), findsOneWidget);
    expect(find.text('Filter by time, budget and mood'), findsOneWidget);
    expect(find.text('Find activities near you'), findsNothing);
    expect(find.text('Explore'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Get started closes it, asks about location and remembers', (
    tester,
  ) async {
    await _launch(tester);
    await tester.tap(find.text('Get started'));
    await _settle(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsNothing);
    expect(find.text('Find activities near you'), findsOneWidget);
    expect(
      await SharedPreferencesAsync().getBool(OnboardingController.seenKey),
      isTrue,
    );
    // Second launch on the same storage.
    await tester.pumpWidget(const SizedBox());
    await _launch(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsNothing);
  });

  testWidgets('fits 375x667 at a large text size without overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _launch(tester);
    expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
