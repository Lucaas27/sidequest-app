import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/features/activities/data/activity_snapshot.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';

void main() {
  late List<Activity> activities;
  late SavedController controller;

  setUp(() async {
    activities = await const SampleActivityRepository().getActivities();
    controller = SavedController();
  });

  tearDown(() => controller.dispose());

  test('starts empty', () {
    expect(controller.saved, isEmpty);
    expect(controller.isSaved(activities[0].id), isFalse);
  });

  test('toggle saves then unsaves', () {
    controller.toggle(activities[0]);
    expect(controller.isSaved(activities[0].id), isTrue);
    controller.toggle(activities[0]);
    expect(controller.isSaved(activities[0].id), isFalse);
    expect(controller.saved, isEmpty);
  });

  test('keeps the order they were saved in', () {
    controller
      ..toggle(activities[2])
      ..toggle(activities[0])
      ..toggle(activities[1]);
    expect(controller.saved.map((a) => a.id), [
      activities[2].id,
      activities[0].id,
      activities[1].id,
    ]);
  });

  test('remove drops one activity and ignores an absent id', () {
    controller
      ..toggle(activities[0])
      ..toggle(activities[1]);
    controller.remove(activities[0].id);
    expect(controller.saved.map((a) => a.id), [activities[1].id]);
    expect(() => controller.remove('missing'), returnsNormally);
  });

  test('notifies on every change', () {
    var calls = 0;
    controller.addListener(() => calls++);
    controller.toggle(activities[0]);
    expect(calls, 1);
    controller.toggle(activities[0]);
    expect(calls, 2);
    controller.toggle(activities[0]);
    controller.remove(activities[0].id);
    expect(calls, 4);
    controller.remove('missing');
    expect(calls, 4);
  });

  test('the list is unmodifiable', () {
    controller.toggle(activities[0]);
    expect(() => controller.saved.add(activities[1]), throwsUnsupportedError);
    expect(() => controller.saved.clear(), throwsUnsupportedError);
  });

  group('changes and tombstones', () {
    late InMemorySharedPreferencesAsync store;
    var now = DateTime.utc(2026, 12, 17, 10);

    SavedController make({DateTime Function()? clock}) => SavedController(
      storage: SharedPreferencesAsync(),
      clock: clock ?? () => now,
    );

    Future<void> seed(List<Activity> items) =>
        SharedPreferencesAsync().setString(
          SavedController.storageKey,
          jsonEncode([for (final a in items) activityToJson(a)]),
        );

    setUp(() {
      now = DateTime.utc(2026, 12, 17, 10);
      store = InMemorySharedPreferencesAsync.empty();
      SharedPreferencesAsyncPlatform.instance = store;
    });

    test('a removal made while loading is still removed after load', () async {
      await seed([activities[0], activities[1]]);
      final gate = Completer<void>();
      SharedPreferencesAsyncPlatform.instance = _SlowStore(store, gate.future);
      final c = make();
      final loading = c.load();
      c.remove(activities[0].id);
      gate.complete();
      await loading;
      expect(c.saved.map((a) => a.id), [activities[1].id]);
      await Future<void>.delayed(Duration.zero);
      final again = make();
      await again.load();
      expect(again.saved.map((a) => a.id), [activities[1].id]);
    });

    test('a pending removal survives a restart', () async {
      await seed([activities[0]]);
      final c = make();
      await c.load();
      c.remove(activities[0].id);
      await Future<void>.delayed(Duration.zero);
      final again = make();
      await again.load();
      expect(again.isSaved(activities[0].id), isFalse);
      expect(again.pendingChanges.single.removed, isTrue);
    });

    test('an older server list cannot restore a removed spot', () async {
      final c = make();
      c.toggle(activities[0]);
      now = now.add(const Duration(minutes: 5));
      c.remove(activities[0].id);
      c.merge([
        SavedChange(
          id: activities[0].id,
          changedAt: now.subtract(const Duration(minutes: 3)),
          snapshot: activityToJson(activities[0]),
        ),
      ]);
      expect(c.isSaved(activities[0].id), isFalse);
      // Equal time keeps local; a newer one wins.
      c.merge([
        SavedChange(
          id: activities[0].id,
          changedAt: c.pendingChanges.single.changedAt,
          snapshot: activityToJson(activities[0]),
        ),
      ]);
      expect(c.isSaved(activities[0].id), isFalse);
      c.merge([
        SavedChange(
          id: activities[0].id,
          changedAt: now.add(const Duration(hours: 1)),
          snapshot: activityToJson(activities[0]),
        ),
      ]);
      expect(c.isSaved(activities[0].id), isTrue);
    });

    test('saving again on purpose beats the tombstone', () async {
      final c = make();
      c.toggle(activities[0]);
      c.toggle(activities[0]);
      c.toggle(activities[0]);
      expect(c.isSaved(activities[0].id), isTrue);
      await Future<void>.delayed(Duration.zero);
      final again = make();
      await again.load();
      expect(again.isSaved(activities[0].id), isTrue);
    });

    test('storage from the previous version still loads', () async {
      await seed([activities[0], activities[1]]);
      final c = make();
      await c.load();
      expect(c.saved.map((a) => a.id), [activities[0].id, activities[1].id]);
      expect(c.pendingChanges, isEmpty);
    });

    test('markSynced only clears the latest change', () {
      final c = make();
      c.toggle(activities[0]);
      final first = c.pendingChanges.single.changedAt;
      c.toggle(activities[0]);
      c.markSynced(activities[0].id, first);
      expect(c.pendingChanges, hasLength(1));
      c.markSynced(activities[0].id, c.pendingChanges.single.changedAt);
      expect(c.pendingChanges, isEmpty);
    });

    test('synced tombstones older than 30 days are dropped', () async {
      final c = make();
      c.toggle(activities[0]);
      c.toggle(activities[0]);
      c.markSynced(activities[0].id, c.pendingChanges.single.changedAt);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(days: 31));
      final again = make();
      await again.load();
      again.toggle(activities[1]);
      await Future<void>.delayed(Duration.zero);
      final raw = await SharedPreferencesAsync().getString(
        SavedController.changesKey,
      );
      expect(raw, isNot(contains(activities[0].id)));
    });
  });
}

final class _SlowStore extends SharedPreferencesAsyncPlatform {
  _SlowStore(this._inner, this._gate);
  final SharedPreferencesAsyncPlatform _inner;
  final Future<void> _gate;

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async {
    await _gate;
    return _inner.getString(key, options);
  }

  @override
  Future<void> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => _inner.setString(key, value, options);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
