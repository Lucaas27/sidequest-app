import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/profile/application/recently_viewed_controller.dart';
import 'package:sidequest/features/profile/application/vibe_defaults_controller.dart';

Activity spot(String id) => Activity(
  id: id,
  title: 'Spot $id',
  category: 'Outdoors',
  neighbourhood: 'Old Town',
  latitude: 37.77,
  longitude: -122.42,
  distanceMiles: 1.5,
  rating: 4.2,
  hostName: 'Town Walks',
  hostUrl: 'https://example.com/walks',
  description: 'A short walk.',
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('RecentlyViewedController', () {
    test('lists the newest first and moves a repeat to the top', () {
      final c = RecentlyViewedController()
        ..record(spot('a'))
        ..record(spot('b'))
        ..record(spot('a'));
      expect([for (final a in c.items) a.id], ['a', 'b']);
    });

    test('keeps only the last 10', () {
      final c = RecentlyViewedController();
      for (var i = 0; i < 12; i++) {
        c.record(spot('s$i'));
      }
      expect(c.items.length, RecentlyViewedController.limit);
      expect(c.items.first.id, 's11');
      expect(c.items.last.id, 's2');
    });

    test('restores order after a restart', () async {
      RecentlyViewedController()
        ..record(spot('a'))
        ..record(spot('b'));
      await pumpEventQueue();

      final restored = RecentlyViewedController();
      await restored.load();
      expect([for (final a in restored.items) a.id], ['b', 'a']);
    });

    test('corrupt storage leaves it empty', () async {
      await SharedPreferencesAsync().setString(
        RecentlyViewedController.storageKey,
        'not json',
      );
      final c = RecentlyViewedController();
      await c.load();
      expect(c.items, isEmpty);
    });
  });

  group('VibeDefaultsController', () {
    test('starts empty', () {
      expect(VibeDefaultsController().isEmpty, isTrue);
    });

    test('saves and restores moods, budget and distance', () async {
      await VibeDefaultsController().save(
        const FilterState(
          moods: {'Creative'},
          maxPriceDollars: 50,
          maxDistanceMiles: 3,
          neighbourhoods: {'Hayes Valley'},
          when: 'Tonight',
        ),
      );

      final restored = VibeDefaultsController();
      expect(await restored.load(), isTrue);
      expect(
        restored.state,
        const FilterState(
          moods: {'Creative'},
          maxPriceDollars: 50,
          maxDistanceMiles: 3,
        ),
      );
    });

    test('saving no limits clears the stored value', () async {
      final c = VibeDefaultsController();
      await c.save(const FilterState(moods: {'Outdoors'}));
      await c.save(const FilterState());
      expect(await VibeDefaultsController().load(), isFalse);
    });
  });
}
