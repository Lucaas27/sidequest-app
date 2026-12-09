import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';

void main() {
  const repository = SampleActivityRepository();

  test('returns at least four valid experiences', () async {
    final activities = [
      for (final a in await repository.getActivities())
        if (a.kind == ActivityKind.experience) a,
    ];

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
      expect(File(a.imageAsset!).existsSync(), isTrue);
    }
  });

  test('the kayak activity uses the kayak photo', () async {
    final kayak = await repository.getActivity('lake-kayak');

    expect(kayak?.imageAsset, 'assets/images/lake-kayaks.jpg');
  });

  test('getActivity finds a known id and returns null otherwise', () async {
    final first = (await repository.getActivities()).first;

    expect((await repository.getActivity(first.id))?.id, first.id);
    expect(await repository.getActivity('nope'), isNull);
  });

  test('has one event and one place, so every kind is visible', () async {
    final all = await repository.getActivities();
    final event = all.singleWhere((a) => a.kind == ActivityKind.event);
    final place = all.singleWhere((a) => a.kind == ActivityKind.place);

    expect(event.startsAt, isNotNull);
    expect(event.venue, isNotNull);
    expect(event.startsAt!.isAfter(DateTime.now()), isTrue);
    expect(place.openingHours, isNotNull);
  });

  test('search distances are measured from the selected city centre', () async {
    const point = GeoPoint(latitude: 55.9533, longitude: -3.1883);
    final original = (await repository.getActivities()).first;
    final result = (await repository.search(ActivityQuery(location: point)))
        .firstWhere((activity) => activity.id == original.id);

    expect(result.distanceKm, greaterThan(original.distanceKm));
  });
}
