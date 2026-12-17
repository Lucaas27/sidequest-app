import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';

import '../activities/experience_samples.dart';

import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';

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
        repository: const ExperienceSampleRepository(),
        filters: f,
        saved: SavedController(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return f;
}

class _RecordingRepository implements ActivityRepository {
  final queries = <ActivityQuery>[];
  @override
  Future<List<Activity>> search(ActivityQuery query) async {
    queries.add(query);
    final all = await const ExperienceSampleRepository().getActivities();
    return queries.length == 1 ? all.take(2).toList() : all.skip(2).toList();
  }

  @override
  Future<List<Activity>> getActivities() =>
      const ExperienceSampleRepository().getActivities();
  @override
  Future<Activity?> getActivity(String id) =>
      const ExperienceSampleRepository().getActivity(id);
}

class _OneRepository implements ActivityRepository {
  const _OneRepository(this.a);
  final Activity a;
  @override
  Future<List<Activity>> search(ActivityQuery query) async => [a];
  @override
  Future<List<Activity>> getActivities() async => [a];
  @override
  Future<Activity?> getActivity(String id) async => a;
}

void main() {
  testWidgets('selected card has no stray dot when the address is empty', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const a = Activity(
      id: 'x',
      title:
          'An extraordinarily long titled evening of jazz, poetry and late '
          'night street food across three riverside venues',
      category: 'Music',
      neighbourhood: '',
      latitude: 51.5,
      longitude: -0.12,
      distanceKm: 0.6,
      rating: null,
      hostName: 'Skiddle',
      hostUrl: 'https://example.com',
      description: '',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MapExplorerScreen(
          repository: _OneRepository(a),
          filters: FilterController(),
          saved: SavedController(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selectedCard')), findsOneWidget);
    expect(find.text('0.6 km'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'moving the fallback map searches only when requested and replaces pins',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _RecordingRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MapExplorerScreen(
            repository: repository,
            filters: FilterController(),
            saved: SavedController(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.queries, hasLength(1));
      expect(find.byKey(const Key('pin-pottery-wheel')), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('fallbackMap')),
        const Offset(-160, 0),
      );
      await tester.pumpAndSettle();
      expect(repository.queries, hasLength(1));
      expect(find.byKey(const Key('searchThisArea')), findsOneWidget);
      await tester.tap(find.byKey(const Key('searchThisArea')));
      await tester.pumpAndSettle();
      expect(repository.queries, hasLength(2));
      expect(
        repository.queries.last.location!.longitude,
        greaterThan(repository.queries.first.location!.longitude),
      );
      expect(repository.queries.last.radiusKm, greaterThan(0));
      expect(find.byKey(const Key('pin-pottery-wheel')), findsNothing);
      expect(find.byKey(const Key('pin-lake-kayak')), findsOneWidget);
    },
  );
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
    expect(find.text('£42'), findsWidgets);
    expect(find.byKey(const Key('selectedCard')), findsOneWidget);
    expect(find.text('Wheel-throwing pottery class'), findsOneWidget);
    expect(find.byKey(const Key('selectedCardImage')), findsOneWidget);
  });

  testWidgets('tapping a pin swaps the selected card', (tester) async {
    await pumpMap(tester);
    await tester.tap(find.byKey(const Key('pin-lake-kayak')));
    await tester.pumpAndSettle();
    expect(find.text('Wheel-throwing pottery class'), findsNothing);
    expect(find.textContaining('Kensington'), findsOneWidget);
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
    final f = FilterController()..apply(const FilterState(maxPrice: 1));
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
        home: const AppShell(repository: ExperienceSampleRepository()),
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
