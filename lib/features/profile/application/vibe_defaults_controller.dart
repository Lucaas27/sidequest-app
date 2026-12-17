import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/market/market.dart';
import '../../discovery/application/filter_controller.dart';
import 'synced_preferences.dart';

/// The user's default filters (moods, budget, distance), stored on the
/// device. [state] is the default [FilterState] when nothing is set. Stored
/// amounts are only read back in the launch market's currency and unit, so
/// defaults saved in another unit are dropped rather than misread.
class VibeDefaultsController extends ChangeNotifier {
  VibeDefaultsController({
    SharedPreferencesAsync? storage,
    DateTime Function()? clock,
  }) : _storage = storage ?? SharedPreferencesAsync(),
       _clock = clock ?? DateTime.now;

  static const String storageKey = 'profile.vibeDefaults';
  static const String changedAtKey = 'profile.vibeDefaults.changedAt';

  final SharedPreferencesAsync _storage;
  final DateTime Function() _clock;
  FilterState _state = const FilterState();

  /// When the person last changed the defaults on this phone, or the time of
  /// the account value taken last. Null when nothing was ever set.
  DateTime? get changedAt => _changedAt;
  DateTime? _changedAt;

  /// Counts changes made by the person (not merges), so sync can tell.
  int get changeSerial => _changeSerial;
  int _changeSerial = 0;

  FilterState get state => _state;

  /// True when no defaults are set.
  bool get isEmpty => _state.isDefault;

  /// Reads the stored defaults. Corrupt data or a storage error keeps the
  /// current state. Returns true when stored defaults were read.
  Future<bool> load() async {
    final serial = _changeSerial;
    try {
      final at = DateTime.tryParse(await _storage.getString(changedAtKey) ?? '')
          ?.toUtc();
      if (serial == _changeSerial && at != null) _changedAt = at;
      final raw = await _storage.getString(storageKey);
      if (raw == null || serial != _changeSerial) return false;
      final j = (jsonDecode(raw) as Map).cast<String, Object?>();
      if (j['currency'] != launchMarket.currency ||
          j['distanceUnit'] != launchMarket.distanceUnit.name) {
        return false;
      }
      _state = FilterState(
        maxDistance: (j['distance']! as num).toDouble(),
        maxPrice: (j['price']! as num).toDouble(),
        moods: {
          for (final m in (j['moods']! as List).cast<String>())
            if (FilterOptions.moods.contains(m)) m,
        },
      );
    } catch (_) {
      return false;
    }
    notifyListeners();
    return true;
  }

  /// Keeps only moods, budget and distance of [next].
  Future<void> save(FilterState next) async {
    _state = FilterState(
      maxDistance: next.maxDistance,
      maxPrice: next.maxPrice,
      moods: next.moods,
    );
    _changedAt = _clock().toUtc();
    _changeSerial++;
    notifyListeners();
    await _store();
  }

  /// Takes the account's moods, and its budget and distance when they are in
  /// the launch market's currency and unit, when [at] is newer than the
  /// phone's own change. Returns true when the values were taken.
  Future<bool> merge(SyncedPreferences server, DateTime at) async {
    final mine = _changedAt;
    if (mine != null && !at.isAfter(mine)) return false;
    final sameMarket =
        server.currency == launchMarket.currency &&
        server.distanceUnit == launchMarket.distanceUnit.name;
    _state = FilterState(
      maxDistance: sameMarket
          ? server.maxDistance ?? _state.maxDistance
          : _state.maxDistance,
      maxPrice: sameMarket
          ? server.maxPrice ?? _state.maxPrice
          : _state.maxPrice,
      moods: {
        for (final m in server.moods)
          if (FilterOptions.moods.contains(m)) m,
      },
    );
    _changedAt = at.toUtc();
    notifyListeners();
    await _store();
    return true;
  }

  /// Removes the defaults and their change time, on the phone and in storage.
  /// This is not a change to send to an account, so the serial stays.
  Future<void> clear() async {
    _state = const FilterState();
    _changedAt = null;
    notifyListeners();
    try {
      await _storage.remove(storageKey);
      await _storage.remove(changedAtKey);
    } catch (_) {
      return;
    }
  }

  Future<void> _store() async {
    try {
      await _storage.setString(changedAtKey, _changedAt!.toIso8601String());
      if (_state.isDefault) {
        await _storage.remove(storageKey);
      } else {
        await _storage.setString(
          storageKey,
          jsonEncode({
            'distance': _state.maxDistance,
            'distanceUnit': launchMarket.distanceUnit.name,
            'price': _state.maxPrice,
            'currency': _state.currency,
            'moods': _state.moods.toList(),
          }),
        );
      }
    } catch (_) {
      return;
    }
  }
}
