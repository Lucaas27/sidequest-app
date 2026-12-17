import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../activities/data/activity_snapshot.dart';
import '../../activities/domain/activity.dart';

/// One saved-spot change as the sync code sees it. [snapshot] is the stored
/// activity JSON; a removal has none.
class SavedChange {
  const SavedChange({
    required this.id,
    required this.changedAt,
    this.removed = false,
    this.pending = false,
    this.snapshot,
  });

  final String id;
  final DateTime changedAt;
  final bool removed;
  final bool pending;
  final Map<String, Object?>? snapshot;

  SavedChange _copy({bool? pending}) => SavedChange(
    id: id,
    changedAt: changedAt,
    removed: removed,
    pending: pending ?? this.pending,
  );
}

/// The activities the user saved, oldest first. Each is stored on the device
/// with a snapshot, so the saved list can be drawn offline.
///
/// Every change also gets a time. A removal is kept as a tombstone, so an
/// older copy of the list, from disk or from the server, cannot bring the
/// spot back. For each id the newer change wins.
class SavedController extends ChangeNotifier {
  SavedController({SharedPreferencesAsync? storage, DateTime Function()? clock})
    : _storage = storage ?? SharedPreferencesAsync(),
      _clock = clock ?? DateTime.now;

  static const String storageKey = 'saved.activities';
  static const String changesKey = 'saved.changes';

  /// Synced removals older than this are forgotten.
  static const Duration tombstoneLife = Duration(days: 30);

  final SharedPreferencesAsync _storage;
  final DateTime Function() _clock;
  final List<Activity> _saved = [];
  final Map<String, SavedChange> _changes = {};
  Future<void>? _loading;
  Future<void> _writes = Future.value();

  List<Activity> get saved => List.unmodifiable(_saved);

  bool isSaved(String id) => _saved.any((a) => a.id == id);

  /// Changes not yet confirmed by the server, oldest first, with snapshots.
  List<SavedChange> get pendingChanges {
    final list = [
      for (final c in _changes.values)
        if (c.pending) _withSnapshot(c),
    ]..sort((a, b) => a.changedAt.compareTo(b.changedAt));
    return list;
  }

  bool get hasPending => _changes.values.any((c) => c.pending);

  /// Spots saved before changes were tracked have no time. They go up as
  /// pending changes at the oldest possible time, so anything the account
  /// already holds for them wins.
  void trackUntracked() {
    var added = false;
    for (final a in _saved) {
      if (_changes.containsKey(a.id)) continue;
      _changes[a.id] = SavedChange(id: a.id, changedAt: _epoch, pending: true);
      added = true;
    }
    if (added) _persist();
  }

  SavedChange _withSnapshot(SavedChange c) {
    final i = _saved.indexWhere((a) => a.id == c.id);
    return SavedChange(
      id: c.id,
      changedAt: c.changedAt,
      removed: c.removed,
      pending: c.pending,
      snapshot: c.removed || i < 0 ? null : activityToJson(_saved[i]),
    );
  }

  /// Reads the stored snapshots and changes. Corrupt data, or a storage
  /// error, leaves the session state as it is. A single bad entry is skipped.
  /// Whatever the user changed before the read finishes wins over what was
  /// stored.
  Future<void> load() {
    final running = _loading;
    if (running != null) return running;
    final f = _load();
    _loading = f;
    return f.whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    final List<Activity> stored;
    final Map<String, SavedChange> storedChanges;
    try {
      final raw = await _storage.getString(storageKey);
      final rawChanges = await _storage.getString(changesKey);
      if (raw == null && rawChanges == null) return;
      stored = raw == null ? const [] : _decode(raw);
      storedChanges = _decodeChanges(rawChanges);
    } catch (_) {
      return;
    }
    final session = Set<String>.of(_changes.keys);
    for (final c in storedChanges.values) {
      if (!session.contains(c.id)) _changes[c.id] = c;
    }
    final sessionItems = _saved.toList();
    _saved
      ..clear()
      ..addAll(
        stored.where(
          (a) => !session.contains(a.id) && _changes[a.id]?.removed != true,
        ),
      )
      ..addAll(sessionItems);
    _prune();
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

  static Map<String, SavedChange> _decodeChanges(String? raw) {
    final result = <String, SavedChange>{};
    if (raw == null) return result;
    try {
      for (final entry in jsonDecode(raw) as List) {
        try {
          final m = (entry as Map).cast<String, Object?>();
          final id = m['id'] as String;
          result[id] = SavedChange(
            id: id,
            changedAt: DateTime.fromMillisecondsSinceEpoch(
              m['changedAt'] as int,
              isUtc: true,
            ),
            removed: m['removed'] == true,
            pending: m['pending'] == true,
          );
        } catch (_) {
          continue;
        }
      }
    } catch (_) {
      return {};
    }
    return result;
  }

  /// A time later than any earlier change to [id].
  DateTime _stamp(String id) {
    final now = _clock().toUtc();
    final prev = _changes[id]?.changedAt;
    if (prev != null && !now.isAfter(prev)) {
      return prev.add(const Duration(milliseconds: 1));
    }
    return DateTime.fromMillisecondsSinceEpoch(
      now.millisecondsSinceEpoch,
      isUtc: true,
    );
  }

  void _record(String id, {required bool removed}) {
    _changes[id] = SavedChange(
      id: id,
      changedAt: _stamp(id),
      removed: removed,
      pending: true,
    );
  }

  void toggle(Activity activity) {
    if (isSaved(activity.id)) {
      _saved.removeWhere((a) => a.id == activity.id);
      _record(activity.id, removed: true);
    } else {
      _saved.add(activity);
      _record(activity.id, removed: false);
    }
    notifyListeners();
    _persist();
  }

  void remove(String id) {
    final before = _saved.length;
    _saved.removeWhere((a) => a.id == id);
    if (_saved.length == before) {
      // Still reading the stored list: the spot may be in it.
      if (_loading == null) return;
      _record(id, removed: true);
      _persist();
      return;
    }
    _record(id, removed: true);
    notifyListeners();
    _persist();
  }

  /// Replaces the stored snapshot of a saved activity with a fresher copy.
  /// Does nothing when [activity] isn't saved.
  void refresh(Activity activity) {
    final i = _saved.indexWhere((a) => a.id == activity.id);
    if (i < 0) return;
    _saved[i] = activity;
    _record(activity.id, removed: false);
    notifyListeners();
    _persist();
  }

  /// Applies the server's changes. For each id the newer `changedAt` wins;
  /// equal times keep the local state. A server item has `id`, `snapshot`
  /// (activity JSON, not needed for a removal), `removed` and `changedAt`.
  void merge(Iterable<SavedChange> serverItems) {
    var changed = false;
    for (final item in serverItems) {
      final local = _changes[item.id];
      final hasItem = isSaved(item.id);
      final localTime = local?.changedAt ?? (hasItem ? _epoch : null);
      if (localTime != null && !item.changedAt.isAfter(localTime)) continue;
      final change = SavedChange(
        id: item.id,
        changedAt: item.changedAt.toUtc(),
        removed: item.removed,
      );
      if (item.removed) {
        _saved.removeWhere((a) => a.id == item.id);
      } else {
        final Activity a;
        try {
          a = activityFromJson(item.snapshot!);
        } catch (_) {
          continue;
        }
        final i = _saved.indexWhere((x) => x.id == item.id);
        if (i < 0) {
          _saved.add(a);
        } else {
          _saved[i] = a;
        }
      }
      _changes[item.id] = change;
      changed = true;
    }
    if (!changed) return;
    _prune();
    notifyListeners();
    _persist();
  }

  static final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(
    0,
    isUtc: true,
  );

  /// Clears the pending mark of [id], only if [changedAt] is still its latest
  /// change. A newer change made meanwhile stays pending.
  void markSynced(String id, DateTime changedAt) {
    final c = _changes[id];
    if (c == null || !c.pending || !c.changedAt.isAtSameMomentAs(changedAt)) {
      return;
    }
    _changes[id] = c._copy(pending: false);
    _prune();
    _persist();
    notifyListeners();
  }

  /// Forgets every saved spot and pending change, on the phone and in
  /// storage. Waits for running reads and writes first so nothing is written
  /// back afterwards.
  Future<void> clear() async {
    _saved.clear();
    _changes.clear();
    notifyListeners();
    await _writes;
    await _loading;
    _saved.clear();
    _changes.clear();
    _writes = _writes.then((_) async {
      try {
        await _storage.remove(storageKey);
        await _storage.remove(changesKey);
      } catch (_) {
        return;
      }
    });
    await _writes;
  }

  void _prune() {
    final cutoff = _clock().toUtc().subtract(tombstoneLife);
    _changes.removeWhere(
      (_, c) => c.removed && !c.pending && c.changedAt.isBefore(cutoff),
    );
  }

  /// A failed write keeps the list for this session only. Writes wait for a
  /// running load, so they never overwrite what it has yet to read, and run
  /// one after another.
  Future<void> _persist() {
    _prune();
    return _writes = _writes.then((_) async {
      try {
        final loading = _loading;
        if (loading != null) await loading;
        await _storage.setString(
          changesKey,
          jsonEncode([
            for (final c in _changes.values)
              {
                'id': c.id,
                'changedAt': c.changedAt.millisecondsSinceEpoch,
                'removed': c.removed,
                'pending': c.pending,
              },
          ]),
        );
        await _storage.setString(
          storageKey,
          jsonEncode([for (final a in _saved) activityToJson(a)]),
        );
      } catch (_) {
        return;
      }
    });
  }
}
