import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';
import 'package:sidequest/features/profile/application/vibe_defaults_controller.dart';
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

  testWidgets('shows Guest with empty states and no sample content', (
    tester,
  ) async {
    await pumpShell(tester);
    await openTab(tester, 'Profile');

    for (final t in [
      'Guest',
      '0 viewed · 0 saved',
      'Recently viewed',
      'Spots you open show up here.',
      'Your vibe defaults',
      'Edit',
      'Preferences',
      'About links',
      'Location services',
      'Active',
      'Weekend event alerts',
      'On',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.textContaining('No defaults yet'), findsOneWidget);
    expect(
      find.textContaining('may earn Sidequest a commission'),
      findsOneWidget,
    );
    for (final t in ['Alex Rivera', 'Wheel-Throwing & Wine', 'Within 3 km']) {
      expect(find.text(t), findsNothing, reason: t);
    }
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

  testWidgets('stored defaults are applied to the feed on start', (
    tester,
  ) async {
    await VibeDefaultsController().save(
      const FilterState(moods: {'Outdoors'}, maxPrice: 50),
    );
    await pumpShell(tester);

    expect(find.byKey(const Key('summary-Outdoors')), findsOneWidget);
    expect(find.byKey(const Key('summary-Under £50')), findsOneWidget);
    await openTab(tester, 'Profile');
    expect(find.text('Outdoors'), findsOneWidget);
    expect(find.text('Under £50'), findsOneWidget);
  });

  testWidgets('Edit opens the Filters sheet in defaults mode and saves', (
    tester,
  ) async {
    await pumpShell(tester);
    await openTab(tester, 'Profile');

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Save defaults'), findsOneWidget);
    expect(find.text('When'), findsNothing);
    await tester.tap(find.byKey(const Key('sheet-Creative')));
    await tester.tap(find.byKey(const Key('price-££')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save defaults'));
    await tester.pumpAndSettle();

    expect(find.text('Creative'), findsOneWidget);
    expect(find.text('Under £50'), findsOneWidget);
    expect(find.textContaining('No defaults yet'), findsNothing);
  });

  testWidgets('opening a spot lists it in Recently viewed; tap reopens it', (
    tester,
  ) async {
    await pumpShell(tester);
    final card = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          (w.key! as ValueKey).value.toString().startsWith('card-'),
    );
    final id = (card.first.evaluate().single.widget.key! as ValueKey).value
        .toString()
        .substring(5);
    // The Map pill covers the middle of the first card at this size, so tap
    // the photo near its top edge.
    await tester.tapAt(tester.getTopLeft(card.first) + const Offset(100, 80));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Profile');

    expect(find.text('1 viewed · 0 saved'), findsOneWidget);
    expect(find.byKey(Key('recent-$id')), findsOneWidget);
    await tester.tap(find.byKey(Key('recent-$id')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsNothing);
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
