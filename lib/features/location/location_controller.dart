import 'package:flutter/foundation.dart';

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/market/launch_cities.dart';
import '../../core/market/market.dart';
import '../activities/domain/activity.dart';
import 'location_service.dart';

class LocationController extends ChangeNotifier {
  LocationController({required this.service, SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const cityKey = 'location.selectedCity';
  final LocationService service;
  final SharedPreferencesAsync _storage;
  String _city = launchMarket.city;
  GeoPoint? _devicePoint;
  LocationAccess? _access;
  bool _loaded = false;
  bool _hasChosenCity = false;
  final Completer<void> _ready = Completer<void>();
  Future<void> get ready => _ready.future;
  bool get needsCityPicker =>
      _access != null && _access != LocationAccess.granted;

  String get city => _city;
  bool get hasChosenCity => _hasChosenCity;
  GeoPoint? get devicePoint => _devicePoint;
  LocationAccess? get access => _access;
  GeoPoint get point => _devicePoint ?? launchCities[_city]!;

  Future<void> load({required bool enabled}) async {
    if (_loaded) return;
    _loaded = true;
    try {
      final stored = await _storage.getString(cityKey);
      if (stored != null && launchCities.containsKey(stored)) {
        _city = stored;
        _hasChosenCity = true;
      }
    } catch (_) {}
    if (enabled) {
      final result = await service.locate();
      _access = result.access;
      _devicePoint = result.point;
    }
    if (!_ready.isCompleted) _ready.complete();
    notifyListeners();
  }

  Future<void> selectCity(String city) async {
    if (!launchCities.containsKey(city)) return;
    _city = city;
    _hasChosenCity = true;
    _devicePoint = null;
    try {
      await _storage.setString(cityKey, city);
    } catch (_) {}
    notifyListeners();
  }

  /// Forgets the chosen city, on the phone and in storage.
  Future<void> clear() async {
    _city = launchMarket.city;
    _hasChosenCity = false;
    _devicePoint = null;
    try {
      await _storage.remove(cityKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refresh({required bool enabled}) async {
    if (enabled) {
      final result = await service.locate();
      _access = result.access;
      _devicePoint = result.point;
    } else {
      _devicePoint = null;
      _access = null;
    }
    notifyListeners();
  }
}
