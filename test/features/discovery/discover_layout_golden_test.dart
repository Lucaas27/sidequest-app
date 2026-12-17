import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';

import '../../support/fake_image_http.dart';

// Layout proofs only: text is drawn as solid blocks and every photo is the
// same one-pixel test image, so these show where things sit, not how photos
// or type look.
Activity _e(
  int i, {
  String? title,
  FeaturedImage? featured,
  bool photo = true,
  double? price = 20,
}) => Activity(
  id: 'e$i',
  title: title ?? 'Event $i',
  category: 'Music',
  neighbourhood: 'London',
  kind: ActivityKind.event,
  latitude: 0,
  longitude: 0,
  distanceKm: 1,
  rating: null,
  startsAt: DateTime.utc(2026, 12, 20 + i, 19),
  venue: 'Fixture Hall',
  price: price == null
      ? const ActivityPrice.unknown()
      : ActivityPrice(from: price, currency: 'GBP'),
  hostName: 'H',
  hostUrl: 'https://example.com',
  description: 'd',
  imageUrl: photo ? 'https://img.test/l-$i.jpg' : null,
  thumbnailUrl: photo ? 'https://img.test/t-$i.jpg' : null,
  featuredImage: featured,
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

const _long =
    'An extremely long event title that keeps going and going so that it '
    'has to be cut off on a narrow phone';

Future<void> _golden(
  WidgetTester t,
  String name,
  List<Activity> items, {
  required double width,
  double height = 844,
}) async {
  HttpOverrides.global = FakeImageHttp();
  addTearDown(() => HttpOverrides.global = null);
  imageCache.clear();
  imageCache.clearLiveImages();
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: DiscoveryFeed(repository: _Repo(items))),
    ),
  );
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  const big = FeaturedImage(
    url: 'https://img.test/l-0.jpg',
    width: 1024,
    height: 576,
  );
  const big1 = FeaturedImage(
    url: 'https://img.test/l-1.jpg',
    width: 1024,
    height: 576,
  );
  final withFeatured = [
    _e(0, featured: big),
    _e(1),
    _e(2, title: _long),
    _e(3),
    _e(4, price: null),
  ];
  final noFeatured = [
    // First photo is too small, a later one is sharp: it is not promoted.
    _e(
      0,
      featured: const FeaturedImage(
        url: 'https://img.test/l-0.jpg',
        width: 300,
        height: 200,
      ),
    ),
    _e(1, featured: big1),
    _e(2, title: _long, photo: false),
    _e(3),
  ];

  testWidgets('featured photo and compact rows, normal phone', (t) async {
    await _golden(t, 'discover_featured_390', withFeatured, width: 390);
  });
  testWidgets('featured photo and compact rows, narrow phone', (t) async {
    await _golden(t, 'discover_featured_320', withFeatured, width: 320);
  });
  testWidgets('no suitable photo gives a compact list only', (t) async {
    await _golden(t, 'discover_compact_390', noFeatured, width: 390);
  });
}
