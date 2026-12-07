import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Test support only; the package is a dependency of shared_preferences.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';

/// Storage whose reads always fail.
base class _FailingStorage extends InMemorySharedPreferencesAsync {
  _FailingStorage() : super.empty();

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) =>
      throw StateError('storage unavailable');
}

/// Storage whose writes always fail.
base class _ReadOnlyStorage extends InMemorySharedPreferencesAsync {
  _ReadOnlyStorage() : super.empty();

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) => throw StateError('storage unavailable');
}

/// Storage whose reads return the value stored when the read started, but
/// only once [release] completes, like a slow platform read.
base class _SlowStorage extends InMemorySharedPreferencesAsync {
  _SlowStorage(super.data) : super.withData();

  final Completer<void> release = Completer<void>();

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) async {
    final value = await super.getBool(key, options);
    await release.future;
    return value;
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('defaults to on when storage is empty', () async {
    final prefs = PreferencesController();
    await prefs.load();

    expect(prefs.locationServices, isTrue);
    expect(prefs.weekendAlerts, isTrue);
  });

  test('setWeekendAlerts notifies once and persists', () async {
    final prefs = PreferencesController();
    var notified = 0;
    prefs.addListener(() => notified++);

    await prefs.setWeekendAlerts(false);
    expect(notified, 1);
    expect(prefs.weekendAlerts, isFalse);

    final other = PreferencesController();
    await other.load();
    expect(other.weekendAlerts, isFalse);

    await prefs.setWeekendAlerts(true);
    final again = PreferencesController();
    await again.load();
    expect(again.weekendAlerts, isTrue);
  });

  test('setLocationServices notifies once and persists', () async {
    final prefs = PreferencesController();
    var notified = 0;
    prefs.addListener(() => notified++);

    await prefs.setLocationServices(false);
    expect(notified, 1);
    expect(prefs.locationServices, isFalse);

    final other = PreferencesController();
    await other.load();
    expect(other.locationServices, isFalse);

    await prefs.setLocationServices(true);
    final again = PreferencesController();
    await again.load();
    expect(again.locationServices, isTrue);
  });

  test('setting the current value does not notify', () async {
    final prefs = PreferencesController();
    var notified = 0;
    prefs.addListener(() => notified++);

    await prefs.setLocationServices(true);
    await prefs.setWeekendAlerts(true);

    expect(notified, 0);
  });

  test('load reads the stored values', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          PreferencesController.locationServicesKey: false,
          PreferencesController.weekendAlertsKey: false,
        });
    final prefs = PreferencesController();
    await prefs.load();

    expect(prefs.locationServices, isFalse);
    expect(prefs.weekendAlerts, isFalse);
  });

  test('reset restores the defaults and clears storage', () async {
    final prefs = PreferencesController();
    await prefs.setLocationServices(false);
    await prefs.setWeekendAlerts(false);
    var notified = 0;
    prefs.addListener(() => notified++);

    await prefs.reset();

    expect(notified, 1);
    expect(prefs.locationServices, isTrue);
    expect(prefs.weekendAlerts, isTrue);
    final other = PreferencesController();
    await other.load();
    expect(other.locationServices, isTrue);
    expect(other.weekendAlerts, isTrue);
  });

  test('a failing storage leaves the defaults and does not throw', () async {
    SharedPreferencesAsyncPlatform.instance = _FailingStorage();
    final prefs = PreferencesController(storage: SharedPreferencesAsync());

    await prefs.load();

    expect(prefs.locationServices, isTrue);
    expect(prefs.weekendAlerts, isTrue);
  });

  test('a failing write keeps the value and does not throw', () async {
    SharedPreferencesAsyncPlatform.instance = _ReadOnlyStorage();
    final prefs = PreferencesController(storage: SharedPreferencesAsync());

    await prefs.setLocationServices(false);
    await prefs.setWeekendAlerts(false);

    expect(prefs.locationServices, isFalse);
    expect(prefs.weekendAlerts, isFalse);
    await prefs.reset();
    expect(prefs.locationServices, isTrue);
  });

  test('a toggle made before load finishes is kept', () async {
    final storage = _SlowStorage({
      PreferencesController.locationServicesKey: true,
      PreferencesController.weekendAlertsKey: false,
    });
    SharedPreferencesAsyncPlatform.instance = storage;
    final prefs = PreferencesController();

    final loading = prefs.load();
    await prefs.setLocationServices(false);
    storage.release.complete();
    await loading;

    expect(prefs.locationServices, isFalse);
    // The untouched preference still takes its stored value.
    expect(prefs.weekendAlerts, isFalse);
    final other = PreferencesController();
    await other.load();
    expect(other.locationServices, isFalse);
  });

  test('a reset made before load finishes is kept', () async {
    final storage = _SlowStorage({
      PreferencesController.locationServicesKey: false,
      PreferencesController.weekendAlertsKey: false,
    });
    SharedPreferencesAsyncPlatform.instance = storage;
    final prefs = PreferencesController();

    final loading = prefs.load();
    final resetting = prefs.reset();
    storage.release.complete();
    await Future.wait([loading, resetting]);

    expect(prefs.locationServices, isTrue);
    expect(prefs.weekendAlerts, isTrue);
  });
}
