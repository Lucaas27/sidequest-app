import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Profile preferences, stored on the device. Both default to on.
class PreferencesController extends ChangeNotifier {
  PreferencesController({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const String locationServicesKey = 'profile.locationServices';
  static const String weekendAlertsKey = 'profile.weekendAlerts';

  final SharedPreferencesAsync _storage;

  bool _locationServices = true;
  bool _weekendAlerts = true;

  // Set once the user changes or resets a preference. load() never
  // overwrites a preference the user has already changed, so a toggle made
  // before the stored values arrive is kept.
  bool _locationServicesChanged = false;
  bool _weekendAlertsChanged = false;

  bool get locationServices => _locationServices;
  bool get weekendAlerts => _weekendAlerts;

  /// Reads the stored values. A missing key keeps its default, and a storage
  /// error leaves both defaults in place. A preference the user changed or
  /// reset while the read was in flight keeps the user's value.
  Future<void> load() async {
    final bool? storedLocationServices;
    final bool? storedWeekendAlerts;
    try {
      storedLocationServices = await _storage.getBool(locationServicesKey);
      storedWeekendAlerts = await _storage.getBool(weekendAlertsKey);
    } catch (_) {
      return;
    }
    if (!_locationServicesChanged && storedLocationServices != null) {
      _locationServices = storedLocationServices;
    }
    if (!_weekendAlertsChanged && storedWeekendAlerts != null) {
      _weekendAlerts = storedWeekendAlerts;
    }
    notifyListeners();
  }

  Future<void> setLocationServices(bool value) async {
    _locationServicesChanged = true;
    if (value == _locationServices) return;
    _locationServices = value;
    notifyListeners();
    await _write(() => _storage.setBool(locationServicesKey, value));
  }

  Future<void> setWeekendAlerts(bool value) async {
    _weekendAlertsChanged = true;
    if (value == _weekendAlerts) return;
    _weekendAlerts = value;
    notifyListeners();
    await _write(() => _storage.setBool(weekendAlertsKey, value));
  }

  /// Clears the stored values and returns both to their defaults.
  Future<void> reset() async {
    _locationServicesChanged = true;
    _weekendAlertsChanged = true;
    _locationServices = true;
    _weekendAlerts = true;
    notifyListeners();
    await _write(() async {
      await _storage.remove(locationServicesKey);
      await _storage.remove(weekendAlertsKey);
    });
  }

  /// A failed write keeps the value for this session only.
  Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      return;
    }
  }
}
