import 'package:flutter_test/flutter_test.dart';

import '../activities/experience_samples.dart';

import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';

void main() {
  late List<Activity> all;

  setUp(() async {
    all = await const ExperienceSampleRepository().getActivities();
  });

  List<String> ids(FilterState f) => [
    for (final a in all)
      if (f.matches(a)) a.id,
  ];

  test('defaults match everything', () {
    const f = FilterState();
    expect(f.maxDistance, 25);
    expect(f.maxPrice, 120);
    expect(f.moods, isEmpty);
    expect(f.when, isNull);
    expect(f.neighbourhoods, isEmpty);
    expect(f.isDefault, isTrue);
    expect(ids(f), hasLength(4));
  });

  test('distance and price are inclusive limits', () {
    expect(ids(const FilterState(maxDistance: 2)), hasLength(2));
    expect(ids(const FilterState(maxPrice: 42)), hasLength(3));
    expect(ids(const FilterState(maxPrice: 41)), hasLength(2));
    expect(ids(const FilterState(maxPrice: 0)), isEmpty);
  });

  test('moods are OR-ed and map to categories', () {
    expect(ids(const FilterState(moods: {'Creative'})), hasLength(2));
    expect(ids(const FilterState(moods: {'Outdoors'})), hasLength(1));
    expect(
      ids(const FilterState(moods: {'Outdoors', 'Food & coffee'})),
      hasLength(2),
    );
  });

  test('neighbourhoods are OR-ed', () {
    expect(
      ids(const FilterState(neighbourhoods: {'Shoreditch'})),
      hasLength(1),
    );
    expect(ids(const FilterState(neighbourhoods: {'Hackney'})), isEmpty);
  });

  test('dimensions are AND-ed', () {
    expect(
      ids(const FilterState(moods: {'Outdoors'}, maxDistance: 1)),
      isEmpty,
    );
  });

  test('filters build queries with device-local date windows', () {
    final now = DateTime(2026, 12, 11, 18, 30);
    final query = const FilterState(
      maxDistance: 4,
      maxPrice: 20,
      moods: {'Cozy night', 'Solo friendly'},
      neighbourhoods: {'Soho'},
      when: 'Tonight',
    ).toQuery(now: now, text: 'art');
    expect(query.radiusKm, 4);
    expect(query.maxPrice, 20);
    expect(query.moods, {'Cozy night', 'Solo friendly'});
    expect(query.neighbourhoods, {'Soho'});
    expect(query.text, 'art');
    expect(query.from, now);
    expect(query.until, DateTime(2026, 12, 12));
    final tomorrow = const FilterState(when: 'Tomorrow').toQuery(now: now);
    expect(tomorrow.from, DateTime(2026, 12, 12));
    expect(tomorrow.until, DateTime(2026, 12, 13));
    for (var day = 11; day <= 13; day++) {
      final weekend = const FilterState(when: 'This weekend')
          .toQuery(now: DateTime(2026, 12, day, 12));
      expect(weekend.from, DateTime(2026, 12, day));
      expect(weekend.until, DateTime(2026, 12, 14));
    }
  });

  test('equality ignores set order', () {
    expect(
      const FilterState(moods: {'Creative', 'Outdoors'}),
      const FilterState(moods: {'Outdoors', 'Creative'}),
    );
    expect(
      const FilterState(moods: {'Creative'}).hashCode,
      const FilterState(moods: {'Creative'}).hashCode,
    );
    expect(const FilterState(when: 'Tonight'), isNot(const FilterState()));
  });

  test('controller notifies on change only and resets', () {
    final c = FilterController();
    var calls = 0;
    c.addListener(() => calls++);
    c.apply(const FilterState());
    expect(calls, 0);
    c.apply(const FilterState(maxDistance: 3));
    expect(calls, 1);
    expect(c.state.maxDistance, 3);
    c.reset();
    expect(calls, 2);
    expect(c.state.isDefault, isTrue);
  });
}
