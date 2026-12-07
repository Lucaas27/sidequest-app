import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/map/presentation/map_explorer_screen.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

Future<FilterController> pumpMap(
  WidgetTester tester, {
  double width = 390,
  FilterController? filters,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = filters ?? FilterController();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MapExplorerScreen(
        repository: const SampleActivityRepository(),
        filters: f,
        saved: SavedController(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return f;
}

void main() {
  testWidgets('shows a pin per activity and selects the first', (tester) async {
    await pumpMap(tester);
    for (final id in [
      'pottery-wheel',
      'listening-bar',
      'pour-over',
      'lake-kayak',
    ]) {
      expect(find.byKey(Key('pin-$id')), findsOneWidget);
    }
    expect(find.text('\$42'), findsWidgets);
    expect(find.byKey(const Key('selectedCard')), findsOneWidget);
    expect(find.text('Wheel-throwing pottery class'), findsOneWidget);
    expect(find.byKey(const Key('cardPhotoPlaceholder')), findsOneWidget);
  });

  testWidgets('tapping a pin swaps the selected card', (tester) async {
    await pumpMap(tester);
    await tester.tap(find.byKey(const Key('pin-lake-kayak')));
    await tester.pumpAndSettle();
    expect(find.text('Wheel-throwing pottery class'), findsNothing);
    expect(find.textContaining('Lake Merced'), findsOneWidget);
  });

  testWidgets('mood pill filters the pins', (tester) async {
    await pumpMap(tester);
    await tester.ensureVisible(find.byKey(const Key('mapMood-Outdoors')));
    await tester.tap(find.byKey(const Key('mapMood-Outdoors')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pin-lake-kayak')), findsOneWidget);
    expect(find.byKey(const Key('pin-pottery-wheel')), findsNothing);
  });

  testWidgets('applied filters hide pins and show the empty state', (
    tester,
  ) async {
    final f = FilterController()..apply(const FilterState(maxPriceDollars: 1));
    await pumpMap(tester, filters: f);
    expect(find.byKey(const Key('mapEmpty')), findsOneWidget);
    expect(find.byKey(const Key('selectedCard')), findsNothing);
  });

  testWidgets('card opens the activity detail', (tester) async {
    await pumpMap(tester);
    await tester.tap(find.byKey(const Key('selectedCard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selectedCard')), findsNothing);
    expect(find.text('Wheel-throwing pottery class'), findsWidgets);
  });

  testWidgets('Map pill on Explore opens the map and List returns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const AppShell(repository: SampleActivityRepository()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mapPill')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selectedCard')), findsOneWidget);
    await tester.tap(find.byKey(const Key('listPill')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mapPill')), findsOneWidget);
  });

  for (final width in [375.0, 390.0, 430.0, 1200.0]) {
    testWidgets('no overflow at $width', (tester) async {
      await pumpMap(tester, width: width);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('selectedCard')), findsOneWidget);
    });
  }
}
