import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';

import 'bare_activity.dart';

void main() {
  const repository = SampleActivityRepository();

  test(
    'search matches FilterState.matches for every filter combination',
    () async {
      final all = await repository.getActivities();
      var compared = 0;
      for (final distance in [0.5, 1, 2, 5, 15]) {
        for (final price in [10, 28, 42, 60, 120]) {
          for (final moods in [
            <String>{},
            {'Creative'},
            {'Outdoors'},
            {'Food & coffee'},
            {'Creative', 'Outdoors'},
            {'Cozy night'},
          ]) {
            for (final hoods in [
              <String>{},
              {'Mission District'},
              {'Hayes Valley', 'Crissy Field'},
            ]) {
              final filter = FilterState(
                maxDistanceMiles: distance.toDouble(),
                maxPriceDollars: price.toDouble(),
                moods: moods,
                neighbourhoods: hoods,
              );
              final expected = [
                for (final a in all)
                  if (filter.matches(a)) a.id,
              ];
              final found = await repository.search(filter.toQuery());
              expect(found.map((a) => a.id), expected, reason: '$filter');
              compared++;
            }
          }
        }
      }
      expect(compared, 450);
    },
  );

  test('an empty query returns every activity', () async {
    final all = await repository.getActivities();
    expect(await repository.search(const ActivityQuery()), all);
  });

  test(
    'text matches title, category and neighbourhood, ignoring case',
    () async {
      Future<List<String>> ids(String text) async => [
        for (final a in await repository.search(ActivityQuery(text: text)))
          a.id,
      ];
      expect(await ids('POTTERY'), ['pottery-wheel']);
      expect(await ids('  hayes  '), ['listening-bar']);
      expect(await ids('outdoors'), ['lake-kayak']);
      expect(await ids('zzz'), isEmpty);
      expect(await ids('   '), hasLength(4));
    },
  );

  group('date window', () {
    final jun5 = DateTime(2027, 6, 5, 20);
    final event = Activity(
      id: 'gig',
      title: 'Gig',
      category: 'Music',
      neighbourhood: 'Soho',
      latitude: 51.5,
      longitude: -0.13,
      distanceMiles: 1,
      rating: 4,
      hostName: 'Venue',
      hostUrl: 'https://example.com',
      description: 'A gig.',
      kind: ActivityKind.event,
      startsAt: jun5,
      endsAt: jun5.add(const Duration(hours: 3)),
    );

    test('keeps an event that overlaps and drops one outside', () {
      expect(
        ActivityQuery(
          from: DateTime(2027, 6, 5),
          until: DateTime(2027, 6, 6),
        ).matches(event),
        isTrue,
      );
      expect(ActivityQuery(from: DateTime(2027, 6, 6)).matches(event), isFalse);
      expect(
        ActivityQuery(until: DateTime(2027, 6, 5, 19)).matches(event),
        isFalse,
      );
    });

    test('never rules out an activity with no date', () {
      expect(
        ActivityQuery(
          from: DateTime(2030),
          until: DateTime(2031),
        ).matches(bareActivity),
        isTrue,
      );
    });

    test('uses dated time slots when there is no start', () {
      final slotted = Activity(
        id: 's',
        title: 'Class',
        category: 'Craft',
        neighbourhood: 'X',
        latitude: 0,
        longitude: 0,
        distanceMiles: 1,
        rating: 4,
        hostName: 'H',
        hostUrl: 'https://example.com',
        description: 'd',
        timeSlots: [
          TimeSlot(timeLabel: '10:00', startsAt: DateTime(2027, 6, 7, 10)),
        ],
      );
      expect(
        ActivityQuery(from: DateTime(2027, 6, 7)).matches(slotted),
        isTrue,
      );
      expect(
        ActivityQuery(until: DateTime(2027, 6, 6)).matches(slotted),
        isFalse,
      );
    });
  });

  test('price rules: free and unknown fit any budget, ranges use from', () {
    expect(const ActivityPrice.free().withinBudget(0), isTrue);
    expect(const ActivityPrice.unknown().withinBudget(0), isTrue);
    expect(const ActivityPrice(from: 20, to: 90).withinBudget(20), isTrue);
    expect(const ActivityPrice(from: 20, to: 90).withinBudget(19), isFalse);
  });
}
