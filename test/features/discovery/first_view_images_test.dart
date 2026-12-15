import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';

import '../../support/fake_image_http.dart';

// Deterministic fixture: twelve events in the shape Ticketmaster sends, a
// 1024x576 photo and a 305x203 small one. Sizes are in the file name, and the
// byte count is an estimate of 0.12 bytes per pixel, not a measurement.
String _large(int i) => 'https://img.test/large-1024x576.jpg?e=$i';
String _small(int i) => 'https://img.test/small-305x203.jpg?e=$i';

int _estimatedBytes(String url) {
  final m = RegExp(r'-(\d+)x(\d+)').firstMatch(url)!;
  return (int.parse(m[1]!) * int.parse(m[2]!) * 0.12).round();
}

Activity _event(int i) => Activity(
  id: 'e$i',
  title: 'Event $i',
  category: 'Music',
  neighbourhood: 'N',
  kind: ActivityKind.event,
  latitude: 0,
  longitude: 0,
  distanceKm: 1,
  rating: null,
  hostName: 'H',
  hostUrl: 'https://example.com',
  description: 'd',
  imageUrl: _large(i),
  thumbnailUrl: _small(i),
  featuredImage: i == 0
      ? FeaturedImage(url: _large(0), width: 1024, height: 576)
      : null,
);

class _Repo implements ActivityRepository {
  final items = [for (var i = 0; i < 12; i++) _event(i)];
  @override
  Future<List<Activity>> getActivities() async => items;
  @override
  Future<List<Activity>> search(ActivityQuery q) async => items;
  @override
  Future<Activity?> getActivity(String id) async => null;
}

void main() {
  for (final (width, height) in [(375.0, 667.0), (390.0, 844.0)]) {
    testWidgets('first view at ${width.round()} wide asks for few photos', (
      t,
    ) async {
      imageCache.clear();
      imageCache.clearLiveImages();
      HttpOverrides.global = FakeImageHttp();
      addTearDown(() => HttpOverrides.global = null);
      final requested = FakeImageHttp.requested;
      t.view.physicalSize = Size(width * 3, height * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DiscoveryFeed(repository: _Repo())),
        ),
      );
      await t.pumpAndSettle();

      final large = requested.where((u) => u.contains('large-')).length;
      final small = requested.where((u) => u.contains('small-')).length;
      final bytes = requested.fold<int>(0, (a, u) => a + _estimatedBytes(u));
      // ignore: avoid_print
      print(
        'PROOF width=$width first-view requests=${requested.length} '
        'large(1024x576)=$large small(305x203)=$small '
        'estimated-bytes=$bytes',
      );
      expect(large, 1, reason: 'one featured photo');
      expect(requested.length, lessThan(12));
    });
  }
}
