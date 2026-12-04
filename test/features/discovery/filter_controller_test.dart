import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';

void main() {
  late List<Activity> all;

  setUp(() async {
    all = await const SampleActivityRepository().getActivities();
  });

  List<String> ids(FilterState f) => [
    for (final a in all)
      if (f.matches(a)) a.id,
  ];

  test('defaults match everything', () {
    const f = FilterState();
    expect(f.maxDistanceMiles, 15);
    expect(f.maxPriceDollars, 120);
    expect(f.moods, isEmpty);
    expect(f.when, isNull);
    expect(f.neighbourhoods, isEmpty);
    expect(f.isDefault, isTrue);
    expect(ids(f), hasLength(4));
  });

  test('distance and price are inclusive limits', () {
    expect(ids(const FilterState(maxDistanceMiles: 2)), hasLength(2));
    expect(ids(const FilterState(maxPriceDollars: 42)), hasLength(3));
    expect(ids(const FilterState(maxPriceDollars: 41)), hasLength(2));
    expect(ids(const FilterState(maxPriceDollars: 0)), isEmpty);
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
      ids(const FilterState(neighbourhoods: {'Mission District'})),
      hasLength(1),
    );
    expect(ids(const FilterState(neighbourhoods: {'Crissy Field'})), isEmpty);
  });

  test('dimensions are AND-ed', () {
    expect(
      ids(const FilterState(moods: {'Outdoors'}, maxDistanceMiles: 1)),
      isEmpty,
    );
  });

  test('Cozy night, Solo friendly and When do not filter', () {
    for (final f in const [
      FilterState(moods: {'Cozy night'}),
      FilterState(moods: {'Solo friendly'}),
      FilterState(when: 'Tonight'),
    ]) {
      expect(ids(f), hasLength(4));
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
    c.apply(const FilterState(maxDistanceMiles: 3));
    expect(calls, 1);
    expect(c.state.maxDistanceMiles, 3);
    c.reset();
    expect(calls, 2);
    expect(c.state.isDefault, isTrue);
  });
}
