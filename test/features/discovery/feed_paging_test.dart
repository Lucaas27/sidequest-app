import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';

Activity _a(String id) => Activity(
  id: id,
  title: 'Spot $id',
  category: 'Craft',
  neighbourhood: 'N',
  latitude: 0,
  longitude: 0,
  distanceKm: 1,
  rating: 4,
  hostName: 'H',
  hostUrl: 'https://example.com',
  description: 'd',
);

class _Fake implements PagedActivityRepository {
  final cursors = <String?>[];
  final queries = <ActivityQuery>[];
  Completer<ActivityPage>? hold;
  bool failNext = false;
  int pages = 2;
  int generation = 0;

  @override
  Future<ActivityPage> searchPage(ActivityQuery q, {String? cursor}) async {
    cursors.add(cursor);
    queries.add(q);
    if (hold != null) return hold!.future;
    if (failNext && cursor != null) {
      failNext = false;
      throw StateError('x');
    }
    final n = cursor == null ? 0 : int.parse(cursor);
    final items = [for (var i = 0; i < 4; i++) _a('g$generation-p$n-$i')];
    return ActivityPage(items, n + 1 < pages ? '${n + 1}' : null);
  }

  @override
  Future<List<Activity>> getActivities() async =>
      (await searchPage(const ActivityQuery())).items;

  @override
  Future<List<Activity>> search(ActivityQuery q) => getActivities();

  @override
  Future<Activity?> getActivity(String id) async => null;
}

Future<void> _pump(WidgetTester t, _Fake f) async {
  t.view.physicalSize = const Size(390, 700);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: DiscoveryFeed(repository: f)),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _toEnd(WidgetTester t) async {
  await t.drag(
    find.byType(SingleChildScrollView).first,
    const Offset(0, -3000),
  );
  await t.pump();
}

void main() {
  testWidgets('typing and filter changes coalesce into one search', (t) async {
    final f = _Fake()..pages = 1;
    await _pump(t, f);
    await t.enterText(find.byKey(const Key('discoverSearch')), 'ar');
    await t.pump(const Duration(milliseconds: 250));
    await t.enterText(find.byKey(const Key('discoverSearch')), 'art');
    await t.tap(find.byKey(const Key('category-Creative')));
    await t.pump(const Duration(milliseconds: 399));
    expect(f.queries, hasLength(1));
    await t.pump(const Duration(milliseconds: 1));
    await t.pump();
    expect(f.queries, hasLength(2));
    expect(f.queries.last.text, 'art');
    expect(f.queries.last.moods, {'Creative'});
    expect(f.queries.last.category, 'Creative');
  });

  testWidgets('appends the second page and stops at the end', (t) async {
    final f = _Fake();
    await _pump(t, f);
    expect(f.cursors, [null]);
    await _toEnd(t);
    await t.pumpAndSettle();
    expect(f.cursors, [null, '1']);
    await _toEnd(t);
    await t.pumpAndSettle();
    expect(f.cursors, [null, '1']);
    expect(
      find.byKey(const Key('card-g0-p1-3'), skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('no second request while one is running', (t) async {
    final f = _Fake();
    await _pump(t, f);
    f.hold = Completer();
    await _toEnd(t);
    await _toEnd(t);
    await t.pump();
    expect(f.cursors, [null, '1']);
    expect(
      find.byKey(const Key('feedLoadingMore'), skipOffstage: false),
      findsOneWidget,
    );
    f.hold!.complete(const ActivityPage([], null));
    await t.pumpAndSettle();
  });

  testWidgets('failure shows a retry row and retry loads the page', (t) async {
    final f = _Fake()..failNext = true;
    await _pump(t, f);
    await _toEnd(t);
    await t.pumpAndSettle();
    final retry = find.byKey(
      const Key('feedLoadMoreRetry'),
      skipOffstage: false,
    );
    expect(retry, findsOneWidget);
    await _toEnd(t);
    await t.pumpAndSettle();
    expect(f.cursors, [null, '1']);
    await t.ensureVisible(retry);
    await t.tap(retry);
    await t.pumpAndSettle();
    expect(f.cursors, [null, '1', '1']);
    expect(
      find.byKey(const Key('feedLoadMoreRetry'), skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('pull to refresh replaces the results', (t) async {
    final f = _Fake();
    await _pump(t, f);
    expect(find.byKey(const Key('card-g0-p0-0')), findsOneWidget);
    f.generation = 1;
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 400),
    );
    await t.pumpAndSettle();
    expect(f.cursors, [null, null]);
    expect(find.byKey(const Key('card-g1-p0-0')), findsOneWidget);
    expect(find.byKey(const Key('card-g0-p0-0')), findsNothing);
  });
}
