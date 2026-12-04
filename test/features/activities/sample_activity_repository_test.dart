import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';

void main() {
  const repository = SampleActivityRepository();

  test('returns at least four valid activities', () async {
    final activities = await repository.getActivities();

    expect(activities.length, greaterThanOrEqualTo(4));
    expect(activities.map((a) => a.id).toSet().length, activities.length);
    for (final a in activities) {
      expect(a.id, isNotEmpty);
      expect(a.title, isNotEmpty);
      expect(a.category, isNotEmpty);
      expect(a.neighbourhood, isNotEmpty);
      expect(a.statusLine, isNotEmpty);
      expect(a.hostName, isNotEmpty);
      expect(a.timeSlots, isNotEmpty);
      expect(a.description, isNotEmpty);
      expect(a.skillLevel, isNotEmpty);
      expect(a.inclusions, isNotEmpty);
      expect(Uri.parse(a.hostUrl).scheme, 'https');
      expect(a.imageAsset, startsWith('assets/images/'));
      expect(File(a.imageAsset).existsSync(), isTrue);
    }
  });

  test('coordinates are approximate and inside San Francisco', () async {
    final activities = await repository.getActivities();

    for (final a in activities) {
      expect(a.latitude, inInclusiveRange(37.6, 37.9));
      expect(a.longitude, inInclusiveRange(-122.6, -122.3));
    }
    expect(
      activities.map((a) => (a.latitude, a.longitude)).toSet().length,
      activities.length,
    );
  });

  test('getActivity finds a known id and returns null otherwise', () async {
    final first = (await repository.getActivities()).first;

    expect((await repository.getActivity(first.id))?.id, first.id);
    expect(await repository.getActivity('nope'), isNull);
  });
}
