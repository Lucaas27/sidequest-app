import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/market/market.dart';
import '../../discovery/application/filter_controller.dart';

/// The user's default filters (moods, budget, distance), stored on the
/// device. [state] is the default [FilterState] when nothing is set. Stored
/// amounts are only read back in the launch market's currency and unit, so
/// defaults saved in another unit are dropped rather than misread.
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
    notifyListeners();
    try {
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
