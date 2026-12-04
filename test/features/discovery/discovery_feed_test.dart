import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/presentation/discovery_destinations.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

class _FakeRepository implements ActivityRepository {
  _FakeRepository(this._future);

  final Future<List<Activity>> _future;

  @override
  Future<List<Activity>> getActivities() => _future;

  @override
  Future<Activity?> getActivity(String id) async => null;
}

Activity _activity(String id, String title) => Activity(
  id: id,
  title: title,
  category: 'Craft',
  neighbourhood: 'Somewhere',
  distanceMiles: 1,
  duration: const Duration(hours: 1),
  groupSize: 4,
  priceDollars: 10,
  rating: 4.5,
  statusLine: 'Open',
  imageAsset: 'assets/images/missing.jpg',
  hostName: 'Host',
  hostUrl: 'https://example.com',
  timeSlots: const [],
);

Future<void> pumpFeed(
  WidgetTester tester, {
  double width = 390,
  ActivityRepository repository = const SampleActivityRepository(),
}) async {
  tester.view.physicalSize = Size(width, 900);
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
    expect(find.text('San Francisco · Under \$50 · Any mood'), findsOneWidget);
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

    expect(find.text('No spots match these filters'), findsOneWidget);
    expect(find.text('0 spots'), findsOneWidget);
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

  testWidgets('summary chips toggle, filter and restore', (tester) async {
    await pumpFeed(tester);
    expect(fillOf(tester, 'toggle-Within 2 mi'), scheme.surfaceContainerLowest);

    await tapChip(tester, 'toggle-Within 2 mi');
    expect(find.text('2 spots'), findsOneWidget);
    expect(find.text(pottery), findsOneWidget);
    expect(find.text(bar), findsOneWidget);
    expect(fillOf(tester, 'toggle-Within 2 mi'), scheme.secondaryContainer);

    await tapChip(tester, 'toggle-Within 2 mi');
    expect(find.text('4 spots'), findsOneWidget);
    expect(fillOf(tester, 'toggle-Within 2 mi'), scheme.surfaceContainerLowest);

    await tapChip(tester, 'toggle-Under \$45');
    expect(find.text('3 spots'), findsOneWidget);
    expect(find.text(kayak), findsNothing);

    await tapChip(tester, 'toggle-Within 2 mi');
    expect(find.text('2 spots'), findsOneWidget);
  });

  testWidgets('no match shows the empty state and Clear filters resets', (
    tester,
  ) async {
    await pumpFeed(tester);

    await tapChip(tester, 'category-Outdoors');
    await tapChip(tester, 'toggle-Under \$45');
    expect(find.text('No spots match these filters'), findsOneWidget);
    expect(find.text('0 spots'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('4 spots'), findsOneWidget);
    expect(fillOf(tester, 'category-All spots'), scheme.onSurface);
    expect(fillOf(tester, 'toggle-Under \$45'), scheme.surfaceContainerLowest);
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

  testWidgets('card, quiz and map push their destinations', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpFeed(tester);
    await tapChip(tester, 'toggle-Within 2 mi');

    Future<void> expectPush(Finder tap, String title) async {
      await tester.ensureVisible(tap);
      await tester.tap(tap);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text('All spots'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('2 spots'), findsOneWidget);
    }

    await expectPush(find.text(bar), bar);
    await expectPush(find.text('Take quiz'), 'Mood Quiz');
    await expectPush(find.byKey(const Key('mapPill')), 'Map');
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
