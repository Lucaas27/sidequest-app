import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../activities/data/activity_snapshot.dart';
import '../../activities/domain/activity.dart';

/// The activities the user saved, oldest first. Each is stored on the device
/// with a snapshot, so the saved list can be drawn offline.
class SavedController extends ChangeNotifier {
  SavedController({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const String storageKey = 'saved.activities';

  final SharedPreferencesAsync _storage;
  final List<Activity> _saved = [];

  List<Activity> get saved => List.unmodifiable(_saved);

  bool isSaved(String id) => _saved.any((a) => a.id == id);

  /// Reads the stored snapshots. Corrupt data, or a storage error, leaves the
  /// session state as it is. A single bad entry is skipped. Spots saved before
  /// the read finishes are kept after the stored ones.
  Future<void> load() async {
    final List<Activity> stored;
    try {
      final raw = await _storage.getString(storageKey);
      if (raw == null) return;
      stored = _decode(raw);
    } catch (_) {
      return;
    }
    final known = {for (final a in stored) a.id};
    final session = _saved.where((a) => !known.contains(a.id)).toList();
    _saved
      ..clear()
      ..addAll(stored)
      ..addAll(session);
    notifyListeners();
  }

  static List<Activity> _decode(String raw) {
    final list = jsonDecode(raw) as List;
    final result = <Activity>[];
    final seen = <String>{};
    for (final entry in list) {
      try {
        final a = activityFromJson((entry as Map).cast<String, Object?>());
        if (seen.add(a.id)) result.add(a);
      } catch (_) {
        continue;
      }
    }
    return result;
  }

  void toggle(Activity activity) {
    if (isSaved(activity.id)) {
      _saved.removeWhere((a) => a.id == activity.id);
    } else {
      _saved.add(activity);
    }
    notifyListeners();
    _persist();
  }

  void remove(String id) {
    final before = _saved.length;
    _saved.removeWhere((a) => a.id == id);
    if (_saved.length == before) return;
    notifyListeners();
    _persist();
  }

  /// Replaces the stored snapshot of a saved activity with a fresher copy.
  /// Does nothing when [activity] isn't saved.
  void refresh(Activity activity) {
    final i = _saved.indexWhere((a) => a.id == activity.id);
    if (i < 0) return;
    _saved[i] = activity;
    notifyListeners();
    _persist();
  }

  /// A failed write keeps the list for this session only.
  Future<void> _persist() async {
    try {
      await _storage.setString(
        storageKey,
        jsonEncode([for (final a in _saved) activityToJson(a)]),
      );
    } catch (_) {
      return;
    }
  }
}
