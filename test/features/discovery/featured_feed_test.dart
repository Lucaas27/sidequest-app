import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/presentation/activity_card.dart';
import 'package:sidequest/features/discovery/presentation/compact_activity_card.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';
import 'package:sidequest/features/discovery/presentation/featured_photo.dart';

import '../../support/fake_image_http.dart';

Activity _a(
  String id, {
  FeaturedImage? featured,
  String? title,
  String? thumb,
  String? imageUrl,
}) => Activity(
  id: id,
  title: title ?? 'Spot $id',
  category: 'Music',
  neighbourhood: 'N',
  latitude: 0,
  longitude: 0,
  distanceKm: 1,
  rating: null,
  hostName: 'H',
  hostUrl: 'https://example.com',
  description: 'd',
  featuredImage: featured,
  thumbnailUrl: thumb,
  imageUrl: imageUrl,
);

const _big = FeaturedImage(
  url: 'https://x.test/big.jpg',
  width: 1024,
  height: 576,
);
const _tiny = FeaturedImage(
  url: 'https://x.test/tiny.jpg',
  width: 300,
  height: 200,
);

class _Repo implements ActivityRepository {
  _Repo(this.items);
  final List<Activity> items;
  @override
  Future<List<Activity>> getActivities() async => items;
  @override
  Future<List<Activity>> search(ActivityQuery q) async => items;
  @override
  Future<Activity?> getActivity(String id) async => null;
}

Future<void> _pump(
  WidgetTester t,
  List<Activity> items, {
  double width = 390,
  Set<String> failing = const {},
}) async {
  HttpOverrides.global = FakeImageHttp(failing: failing);
  addTearDown(() => HttpOverrides.global = null);
  t.view.physicalSize = Size(width, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: DiscoveryFeed(repository: _Repo(items))),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('pickFeatured', () {
    test('features only the first event, never a later one', () {
      final items = [
        _a('a', featured: _tiny),
        _a('b', featured: _big),
        _a('c', featured: _big),
      ];
      expect(pickFeatured(items, frameWidth: 350, pixelRatio: 3), isNull);
      expect(
        pickFeatured(
          [_a('b', featured: _big), ...items],
          frameWidth: 350,
          pixelRatio: 3,
        )?.id,
        'b',
      );
    });

    test('is null when the first photo is missing', () {
      expect(
        pickFeatured(
          [_a('a'), _a('b', featured: _big)],
          frameWidth: 350,
          pixelRatio: 3,
        ),
        isNull,
      );
      expect(pickFeatured([], frameWidth: 350, pixelRatio: 3), isNull);
    });

    test('rejects a photo with a very different shape', () {
      const tall = FeaturedImage(
        url: 'https://x.test/t.jpg',
        width: 1000,
        height: 1000,
      );
      expect(
        pickFeatured([_a('a', featured: tall)], frameWidth: 350, pixelRatio: 2),
        isNull,
      );
    });

    test('is null when the first photo failed, and b is not promoted', () {
      final items = [_a('a', featured: _big), _a('b', featured: _big)];
      expect(
        pickFeatured(items, frameWidth: 350, pixelRatio: 2, skip: {'a'}),
        isNull,
      );
    });
  });

  testWidgets('shows one large card and compact cards, no repeats', (t) async {
    await _pump(t, [
      _a('a', featured: _big),
      _a('b', featured: _big),
      _a('c', featured: _big),
      _a('d'),
    ]);
    expect(find.byType(ActivityCard), findsOneWidget);
    expect(t.widget(find.byKey(const Key('card-a'))), isA<ActivityCard>());
    expect(find.byType(CompactActivityCard), findsNWidgets(3));
    expect(find.byKey(const Key('card-a')), findsOneWidget);
  });

  testWidgets('a sharp later photo is not promoted over a tiny first', (
    t,
  ) async {
    await _pump(t, [_a('a', featured: _tiny), _a('b', featured: _big)]);
    expect(find.byType(ActivityCard), findsNothing);
    expect(find.byType(CompactActivityCard), findsNWidgets(2));
    final ay = t.getTopLeft(find.byKey(const Key('card-a'))).dy;
    final by = t.getTopLeft(find.byKey(const Key('card-b'))).dy;
    expect(ay, lessThan(by));
  });

  testWidgets('a large photo that fails drops to the compact list', (t) async {
    await _pump(t, [_a('a', featured: _big), _a('b')], failing: {_big.url});
    expect(find.byType(ActivityCard), findsNothing);
    expect(find.byType(CompactActivityCard), findsNWidgets(2));
    expect(find.byKey(const Key('card-a')), findsOneWidget);
  });

  testWidgets('shows only compact cards when no photo is sharp enough', (
    t,
  ) async {
    await _pump(t, [_a('a', featured: _tiny), _a('b')]);
    expect(find.byType(ActivityCard), findsNothing);
    expect(find.byType(CompactActivityCard), findsNWidgets(2));
  });

  testWidgets('a narrow phone still gets a compact row with a long title', (
    t,
  ) async {
    await _pump(t, [_a('a', title: 'A very long title ' * 8)], width: 320);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('compactThumbnail')), findsOneWidget);
  });

  testWidgets('saving works from both card types', (t) async {
    await _pump(t, [_a('a', featured: _big), _a('b')]);
    await t.tap(find.bySemanticsLabel('Save Spot a'));
    await t.tap(find.bySemanticsLabel('Save Spot b'));
    await t.pump();
    expect(find.bySemanticsLabel('Remove Spot a from saved'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove Spot b from saved'), findsOneWidget);
  });

  testWidgets('a search leaves the order and shows no large photo', (t) async {
    await _pump(t, [_a('a', featured: _big), _a('b')]);
    await t.enterText(find.byType(TextField).first, 'spot');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(find.byType(ActivityCard), findsNothing);
    expect(find.byType(CompactActivityCard), findsNWidgets(2));
  });
}
