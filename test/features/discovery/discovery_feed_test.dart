import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';

import '../activities/experience_samples.dart';

import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/presentation/discovery_destinations.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

class _FakeRepository implements ActivityRepository {
  _FakeRepository(this._future);

  final Future<List<Activity>> _future;

  @override
  Future<List<Activity>> getActivities() => _future;

  @override
  Future<List<Activity>> search(ActivityQuery query) => _future;

  @override
  Future<Activity?> getActivity(String id) async => null;
}

/// Answers each call from [results] in turn; a null entry throws.
class _CountingRepository implements ActivityRepository {
  _CountingRepository(this.results);

  final List<List<Activity>?> results;
  int calls = 0;

  Future<List<Activity>> _next() async {
    final r = results[calls < results.length ? calls : results.length - 1];
    calls++;
    if (r == null) throw StateError('down');
    return r;
  }

  @override
  Future<List<Activity>> getActivities() => _next();

  @override
  Future<List<Activity>> search(ActivityQuery query) => _next();

  @override
  Future<Activity?> getActivity(String id) async => null;
}

Activity _activity(String id, String title) => Activity(
  id: id,
  title: title,
  category: 'Craft',
  neighbourhood: 'Somewhere',
  latitude: 37.77,
  longitude: -122.42,
  distanceKm: 1,
  duration: const Duration(hours: 1),
  groupSize: 4,
  price: const ActivityPrice(from: 10),
  rating: 4.5,
  statusLine: 'Open',
  imageAsset: 'assets/images/missing.jpg',
  hostName: 'Host',
  hostUrl: 'https://example.com',
  timeSlots: const [],
  description: 'A description.',
  inclusions: const ['Equipment'],
  skillLevel: 'All levels',
  hostVerified: true,
);

Future<void> pumpFeed(
  WidgetTester tester, {
  double width = 390,
  double height = 1400,
  ActivityRepository repository = const ExperienceSampleRepository(),
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: AppShell(repository: repository),
    ),
  );
  await tester.pumpAndSettle();
}

const pottery = 'Wheel-throwing pottery class';
const bar = 'Vinyl listening bar night';
const pourOver = 'Pour-over coffee workshop';
const kayak = 'Sunrise lake kayak paddle';

Future<void> tapChip(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Color? fillOf(WidgetTester tester, String key) =>
    (tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byKey(Key(key)),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration)
        .color;

void main() {
  final scheme = AppTheme.light().colorScheme;

  testWidgets('shows all four cards and the count by default', (tester) async {
    await pumpFeed(tester);

    for (final t in [pottery, bar, pourOver, kayak]) {
      expect(find.text(t), findsOneWidget);
    }
    expect(find.text('4 spots'), findsOneWidget);
    expect(find.text('Near you · Under £50 · Any mood'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
  });

  testWidgets('cards come from the injected repository', (tester) async {
    await pumpFeed(
      tester,
      repository: _FakeRepository(
        Future.value([_activity('a', 'Alpha'), _activity('b', 'Beta')]),
      ),
    );

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.text(pottery), findsNothing);
    expect(find.text('2 spots'), findsOneWidget);
  });

  testWidgets('empty repository shows the empty state', (tester) async {
    await pumpFeed(tester, repository: _FakeRepository(Future.value([])));

    expect(find.text('No activities available right now'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
    expect(find.text('0 spots'), findsOneWidget);
  });

  testWidgets('empty feed offers Try again, which loads again', (tester) async {
    final repo = _CountingRepository([
      [],
      [_activity('a', 'Alpha')],
    ]);
    await pumpFeed(tester, repository: repo);
    expect(find.text('No activities available right now'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(repo.calls, 2);
  });

  testWidgets('empty feed button is not covered by the Map pill at 375x667', (
    tester,
  ) async {
    await pumpFeed(
      tester,
      width: 375,
      height: 667,
      repository: _FakeRepository(Future.value([])),
    );
    final button = tester.getRect(find.text('Try again'));
    final pill = tester.getRect(find.byKey(const Key('mapPill')));
    expect(button.overlaps(pill), isFalse);
  });

  testWidgets('failed load shows a message, a hint and Retry', (tester) async {
    final repo = _CountingRepository([
      null,
      [_activity('a', 'Alpha')],
    ]);
    await pumpFeed(tester, repository: repo, width: 375);
    expect(find.text('Nothing loaded yet'), findsOneWidget);
    expect(
      find.textContaining('needs a connection the first time'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.text('Retry'));
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('Retry'),
                  matching: find.byType(InkWell),
                )
                .first,
          )
          .height,
      greaterThanOrEqualTo(44),
    );
    expect(size.width, greaterThan(0));

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Nothing loaded yet'), findsNothing);
  });

  testWidgets('category chips filter the list', (tester) async {
    await pumpFeed(tester);

    expect(fillOf(tester, 'category-All spots'), scheme.onSurface);
    expect(fillOf(tester, 'category-Creative'), scheme.surfaceContainer);

    await tapChip(tester, 'category-Creative');
    expect(find.text(pottery), findsOneWidget);
    expect(find.text(bar), findsOneWidget);
    expect(find.text(pourOver), findsNothing);
    expect(find.text(kayak), findsNothing);
    expect(find.text('2 spots'), findsOneWidget);
    expect(fillOf(tester, 'category-Creative'), scheme.onSurface);
    expect(fillOf(tester, 'category-All spots'), scheme.surfaceContainer);

    await tapChip(tester, 'category-Outdoors');
    expect(find.text(kayak), findsOneWidget);
    expect(find.text('1 spot'), findsOneWidget);

    await tapChip(tester, 'category-Food and drink');
    expect(find.text(pourOver), findsOneWidget);
    expect(find.text('1 spot'), findsOneWidget);

    await tapChip(tester, 'category-All spots');
    expect(find.text('4 spots'), findsOneWidget);
  });

  testWidgets('favourite toggles and does not navigate', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpFeed(tester);
    final save = find.bySemanticsLabel('Save $pottery');
    final saved = find.bySemanticsLabel('Remove $pottery from saved');

    expect(save, findsOneWidget);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved, findsOneWidget);
    expect(save, findsNothing);
    expect(find.byType(DestinationPlaceholder), findsNothing);

    await tester.tap(saved);
    await tester.pumpAndSettle();
    expect(save, findsOneWidget);
    expect(find.text('Back'), findsNothing);
    expect(find.text('4 spots'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('shows loading, then the list', (tester) async {
    final completer = Completer<List<Activity>>();
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(repository: _FakeRepository(completer.future)),
      ),
    );

    expect(find.byKey(const Key('feedLoading')), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);

    completer.complete([_activity('a', 'Alpha')]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feedLoading')), findsNothing);
    expect(find.text('Alpha'), findsOneWidget);
  });

  testWidgets('card and quiz push their destinations', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpFeed(tester);

    Future<void> expectPush(Finder tap, String title) async {
      await tester.ensureVisible(tap);
      await tester.tap(tap);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text('All spots'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('4 spots'), findsOneWidget);
    }

    await expectPush(find.text(bar), bar);
    await expectPush(find.text('Take quiz'), 'Quick Match');
    semantics.dispose();
  });

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('no overflow at $width and last card clears the Map pill', (
      tester,
    ) async {
      await pumpFeed(tester, width: width);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();

      final lastCard = tester.getRect(find.byKey(const Key('card-lake-kayak')));
      final pill = tester.getRect(find.byKey(const Key('mapPill')));
      expect(lastCard.bottom, lessThanOrEqualTo(pill.top));
      expect(tester.takeException(), isNull);
    });
  }
}
