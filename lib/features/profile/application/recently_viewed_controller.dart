import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../activities/data/activity_snapshot.dart';
import '../../activities/domain/activity.dart';

/// The last activities the user opened, newest first. Each is stored on the
/// device with a snapshot, as saved spots are.
class RecentlyViewedController extends ChangeNotifier {
  RecentlyViewedController({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const String storageKey = 'recent.activities';
  static const int limit = 10;

  final SharedPreferencesAsync _storage;
  final List<Activity> _items = [];

  List<Activity> get items => List.unmodifiable(_items);

  /// Reads the stored snapshots. Corrupt data or a storage error leaves the
  /// session state as it is. Activities opened before the read finishes stay
  /// ahead of the stored ones.
  Future<void> load() async {
    final List<Activity> stored;
    try {
      final raw = await _storage.getString(storageKey);
      if (raw == null) return;
      stored = _decode(raw);
    } catch (_) {
      return;
    }
    final known = {for (final a in _items) a.id};
    final merged = [
      ..._items,
      for (final a in stored)
        if (!known.contains(a.id)) a,
    ];
    _items
      ..clear()
      ..addAll(merged.take(limit));
    notifyListeners();
  }

  static List<Activity> _decode(String raw) {
    final result = <Activity>[];
    final seen = <String>{};
    for (final entry in jsonDecode(raw) as List) {
      try {
        final a = activityFromJson((entry as Map).cast<String, Object?>());
        if (seen.add(a.id)) result.add(a);
      } catch (_) {
        continue;
      }
    }
    return result;
  }

  /// Puts [activity] first. An activity already in the list moves up, and the
  /// oldest falls off past [limit].
  void record(Activity activity) {
    _items.removeWhere((a) => a.id == activity.id);
    _items.insert(0, activity);
    if (_items.length > limit) _items.removeRange(limit, _items.length);
    notifyListeners();
    _persist();
  }

  /// Forgets every viewed spot, on the phone and in storage.
  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    try {
      await _storage.remove(storageKey);
    } catch (_) {
      return;
    }
  }

  /// A failed write keeps the list for this session only.
  Future<void> _persist() async {
    try {
      await _storage.setString(
        storageKey,
        jsonEncode([for (final a in _items) activityToJson(a)]),
      );
    } catch (_) {
      return;
    }
  }
}
