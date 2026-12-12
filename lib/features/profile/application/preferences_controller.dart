import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Profile preferences, stored on the device. Each defaults to on.
///
/// Weekend event alerts were removed because nothing sends alerts yet. They
/// return with push under #98. An old 'profile.weekendAlerts' value left in
/// storage is ignored.
class PreferencesController extends ChangeNotifier {
  PreferencesController({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const String locationServicesKey = 'profile.locationServices';

  final SharedPreferencesAsync _storage;

  bool _locationServices = true;

  // Set once the user changes or resets a preference. load() never
  // overwrites a preference the user has already changed, so a toggle made
  // before the stored values arrive is kept.
  bool _locationServicesChanged = false;

  bool get locationServices => _locationServices;

  /// Reads the stored values. A missing key keeps its default, and a storage
  /// error leaves the defaults in place. A preference the user changed or
  /// reset while the read was in flight keeps the user's value.
  Future<void> load() async {
    final bool? storedLocationServices;
    try {
      storedLocationServices = await _storage.getBool(locationServicesKey);
    } catch (_) {
      return;
    }
    if (!_locationServicesChanged && storedLocationServices != null) {
      _locationServices = storedLocationServices;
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

  /// Clears the stored values and returns them to their defaults.
  Future<void> reset() async {
    _locationServicesChanged = true;
    _locationServices = true;
    notifyListeners();
    await _write(() => _storage.remove(locationServicesKey));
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
