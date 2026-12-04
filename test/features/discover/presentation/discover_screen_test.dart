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

bool _isSelected(WidgetTester tester, String label) {
  final pills = tester.widgetList<PillChoice>(find.byType(PillChoice));
  return pills.firstWhere((pill) => pill.label == label).selected;
}

void main() {
  testWidgets('shows every Discover section', (tester) async {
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

  testWidgets('time selector keeps exactly one choice', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());

    await tester.tap(find.text('1–3 hrs'));
    await tester.pumpAndSettle();

    expect(_isSelected(tester, '1–3 hrs'), isTrue);
    expect(_isSelected(tester, 'Under 1 hr'), isFalse);
  });

  testWidgets('mood chips toggle on and off', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());

    expect(_isSelected(tester, 'Romantic'), isFalse);
    await tester.tap(find.text('Romantic'));
    await tester.pumpAndSettle();
    expect(_isSelected(tester, 'Romantic'), isTrue);

    await tester.tap(find.text('Romantic'));
    await tester.pumpAndSettle();
    expect(_isSelected(tester, 'Romantic'), isFalse);
  });

  testWidgets('Find a quest opens Quest Reveal', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());

    await tester.tap(find.text('Find a quest'));
    await tester.pumpAndSettle();

    expect(find.text('Film school night'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
  });

  testWidgets('no overflow at 100% text scale', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('no overflow at 200% text scale', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('no overflow at 200% text on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
