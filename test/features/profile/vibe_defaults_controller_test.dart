import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Test support only; the package is a dependency of shared_preferences.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/profile/application/vibe_defaults_controller.dart';

void main() {
  late SharedPreferencesAsync storage;

  setUp(() {
    // In-memory preferences leak between tests unless reset.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    storage = SharedPreferencesAsync();
  });

  test('saved defaults come back in the launch market units', () async {
    final first = VibeDefaultsController(storage: storage);
    await first.save(
      const FilterState(maxDistance: 5, maxPrice: 50, moods: {'Outdoors'}),
    );

    final second = VibeDefaultsController(storage: storage);
    expect(await second.load(), isTrue);
    expect(second.state.maxDistance, 5);
    expect(second.state.maxPrice, 50);
    expect(second.state.currency, 'GBP');
    expect(second.state.moods, {'Outdoors'});
  });

  test('defaults saved in miles or dollars are dropped, not misread', () async {
    await storage.setString(
      VibeDefaultsController.storageKey,
      jsonEncode({
        'distance': 3,
        'price': 50,
        'moods': ['Outdoors'],
        'currency': 'USD',
        'distanceUnit': 'miles',
      }),
    );

    final controller = VibeDefaultsController(storage: storage);
    expect(await controller.load(), isFalse);
    expect(controller.state, const FilterState());
  });

  test('defaults with no unit record are dropped', () async {
    await storage.setString(
      VibeDefaultsController.storageKey,
      jsonEncode({'distance': 3, 'price': 50, 'moods': <String>[]}),
    );

    final controller = VibeDefaultsController(storage: storage);
    expect(await controller.load(), isFalse);
    expect(controller.isEmpty, isTrue);
  });
}
