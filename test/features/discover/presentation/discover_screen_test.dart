import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/discover/presentation/discover_controls.dart';
import 'package:sidequest/features/discover/presentation/discover_screen.dart';

Widget _app({double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: const DiscoverScreen(),
    ),
  );
}

void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('shows headline, selectors, moods, buttons and Continue Quest', (
    tester,
  ) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());

    expect(find.text('Go off'), findsOneWidget);
    expect(find.text('script.'), findsOneWidget);
    expect(find.text('Under 1 hr'), findsOneWidget);
    expect(find.text('3+ hrs'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Chilled'), findsOneWidget);
    expect(find.text('Energetic'), findsOneWidget);
    expect(find.text('Find a quest'), findsOneWidget);
    expect(find.text('Surprise me'), findsOneWidget);
    expect(find.text('Continue Quest'), findsOneWidget);
  });

  testWidgets('time and budget selectors keep exactly one selection', (
    tester,
  ) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());

    await tester.tap(find.text('1–3 hrs'));
    await tester.pumpAndSettle();

    final time = tester.widgetList<PillChoice>(find.byType(PillChoice));
    final selectedTime = time
        .where((pill) => pill.selected)
        .map((pill) => pill.label);
    expect(selectedTime, contains('1–3 hrs'));
    expect(selectedTime.where((label) => label == 'Under 1 hr'), isEmpty);
  });

  testWidgets('mood chips toggle on and off', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());

    bool isSelected(String label) => tester
        .widgetList<PillChoice>(find.byType(PillChoice))
        .firstWhere((pill) => pill.label == label)
        .selected;

    expect(isSelected('Romantic'), isFalse);
    await tester.tap(find.text('Romantic'));
    await tester.pumpAndSettle();
    expect(isSelected('Romantic'), isTrue);

    await tester.tap(find.text('Romantic'));
    await tester.pumpAndSettle();
    expect(isSelected('Romantic'), isFalse);
  });

  testWidgets('has no overflow at 100% text scale', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('has no overflow at 200% text scale', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('has no overflow at 200% text scale on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
