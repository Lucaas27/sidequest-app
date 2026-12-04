import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';
import 'package:sidequest/features/profile/presentation/profile_screen.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

Future<void> pumpShell(WidgetTester tester, {double width = 390}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.light(), home: const AppShell()),
  );
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(InkResponse), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> tapRow(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Matcher toggled(bool on) => isSemantics(hasToggledState: true, isToggled: on);

SemanticsNode row(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(RegExp('^$label')));

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('shows the Stitch content and no images', (tester) async {
    await pumpShell(tester);
    await openTab(tester, 'Profile');

    for (final t in [
      'Alex Rivera',
      'Mission District · San Francisco',
      '12 spots visited · 3 saved',
      'Recently viewed',
      'Wheel-Throwing & Wine',
      'Your vibe defaults',
      'Edit quiz',
      'Creative',
      'Outdoors',
      'Under \$50',
      'Within 3 mi',
      'Preferences',
      'Location services',
      'Active',
      'Weekend event alerts',
      'On',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Profile placeholder'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
  });

  testWidgets('tapping a preference toggles and stores it', (tester) async {
    await pumpShell(tester);
    await openTab(tester, 'Profile');
    final handle = tester.ensureSemantics();

    expect(row(tester, 'Weekend event alerts'), toggled(true));
    await tapRow(tester, 'Weekend event alerts');
    await tester.pumpAndSettle();
    expect(find.text('On'), findsNothing);
    expect(find.text('Off'), findsOneWidget);
    expect(row(tester, 'Weekend event alerts'), toggled(false));
    expect(
      await SharedPreferencesAsync().getBool(
        PreferencesController.weekendAlertsKey,
      ),
      isFalse,
    );

    await tapRow(tester, 'Location services');
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsNothing);
    expect(find.text('Off'), findsNWidgets(2));
    expect(row(tester, 'Location services'), toggled(false));
    handle.dispose();
  });

  testWidgets('a new shell restores the saved values, reset clears them', (
    tester,
  ) async {
    await pumpShell(tester);
    await openTab(tester, 'Profile');
    await tapRow(tester, 'Weekend event alerts');
    await tester.pumpAndSettle();

    final restored = PreferencesController();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(preferences: restored),
      ),
    );
    await tester.pumpAndSettle();
    await openTab(tester, 'Profile');
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);

    await restored.reset();
    await tester.pumpAndSettle();
    expect(find.text('Off'), findsNothing);
    expect(find.text('On'), findsOneWidget);
  });

  testWidgets('Edit quiz opens the Mood Quiz tab', (tester) async {
    await pumpShell(tester);
    await openTab(tester, 'Profile');

    await tester.tap(find.text('Edit quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Mood Quiz placeholder'), findsOneWidget);
  });

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('renders at $width px with 48 px rows', (tester) async {
      await pumpShell(tester, width: width);
      await openTab(tester, 'Profile');

      expect(tester.takeException(), isNull);
      for (final row in ['Location services', 'Weekend event alerts']) {
        final inkWell = find.ancestor(
          of: find.text(row),
          matching: find.byType(InkWell),
        );
        expect(tester.getSize(inkWell).height, greaterThanOrEqualTo(48));
      }
    });
  }
}
