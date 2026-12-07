import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../discovery/application/filter_controller.dart';

/// The user's default filters (moods, budget, distance), stored on the
/// device. [state] is the default [FilterState] when nothing is set.
class VibeDefaultsController extends ChangeNotifier {
  VibeDefaultsController({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const String storageKey = 'profile.vibeDefaults';

  final SharedPreferencesAsync _storage;
  FilterState _state = const FilterState();

  FilterState get state => _state;

  /// True when no defaults are set.
  bool get isEmpty => _state.isDefault;

  /// Reads the stored defaults. Corrupt data or a storage error keeps the
  /// current state. Returns true when stored defaults were read.
  Future<bool> load() async {
    try {
      final raw = await _storage.getString(storageKey);
      if (raw == null) return false;
      final j = (jsonDecode(raw) as Map).cast<String, Object?>();
      _state = FilterState(
        maxDistanceMiles: (j['distance']! as num).toDouble(),
        maxPriceDollars: (j['price']! as num).toDouble(),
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
      maxDistanceMiles: next.maxDistanceMiles,
      maxPriceDollars: next.maxPriceDollars,
      moods: next.moods,
    );
    notifyListeners();
    try {
      if (_state.isDefault) {
        await _storage.remove(storageKey);
      } else {
        await _storage.setString(
          storageKey,
          jsonEncode({
            'distance': _state.maxDistanceMiles,
            'price': _state.maxPriceDollars,
            'moods': _state.moods.toList(),
          }),
        );
      }
    } catch (_) {
      return;
    }
  }
}
