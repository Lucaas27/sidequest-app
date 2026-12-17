import 'dart:async';

import 'package:sidequest/features/map/presentation/map_surface.dart';

// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Keeps every test file off real storage: [AppShell] creates a
/// [PreferencesController] that reads it. Every map is the offline
/// [FallbackMapSurface], so no MapLibre platform view or network is used.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  useFallbackMapSurface = true;
  // Tests start as a person who already saw the welcome page, so it does not
  // stand in front of the screen under test. welcome_test.dart starts fresh.
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({
        'onboarding.seen': true,
        'onboarding.locationExplained': true,
      });
  await testMain();
}
