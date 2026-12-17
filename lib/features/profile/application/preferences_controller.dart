import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'synced_preferences.dart';

/// The Profile preferences, stored on the device. Each defaults to on.
///
/// Weekend event alerts were removed because nothing sends alerts yet. They
/// return with push under #98. An old 'profile.weekendAlerts' value left in
/// storage is ignored.
class PreferencesController extends ChangeNotifier {
  PreferencesController({
    SharedPreferencesAsync? storage,
    DateTime Function()? clock,
  }) : _storage = storage ?? SharedPreferencesAsync(),
       _clock = clock ?? DateTime.now;

  static const String locationServicesKey = 'profile.locationServices';

  static const String changedAtKey = 'profile.locationServices.changedAt';

  final SharedPreferencesAsync _storage;
  final DateTime Function() _clock;

  /// When the person last changed a preference on this phone, or the time of
  /// the account value taken last. Null when nothing was ever set.
  DateTime? get changedAt => _changedAt;
  DateTime? _changedAt;

  /// Counts changes made by the person (not merges), so sync can tell.
  int get changeSerial => _changeSerial;
  int _changeSerial = 0;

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
    DateTime? storedAt;
    try {
      storedLocationServices = await _storage.getBool(locationServicesKey);
      storedAt = DateTime.tryParse(await _storage.getString(changedAtKey) ?? '')
          ?.toUtc();
    } catch (_) {
      return;
    }
    if (!_locationServicesChanged) {
      if (storedLocationServices != null) {
        _locationServices = storedLocationServices;
      }
      _changedAt = storedAt;
    }
    notifyListeners();
  }

  Future<void> setLocationServices(bool value) async {
    _locationServicesChanged = true;
    if (value == _locationServices) return;
    _locationServices = value;
    _stamp();
    notifyListeners();
    await _write(() async {
      await _storage.setBool(locationServicesKey, value);
      await _storeChangedAt();
    });
  }

  /// Takes the account's value when [at] is newer than the phone's own
  /// change. Returns true when the value was taken.
  Future<bool> merge(SyncedPreferences server, DateTime at) async {
    final mine = _changedAt;
    if (mine != null && !at.isAfter(mine)) return false;
    _changedAt = at.toUtc();
    _locationServicesChanged = true;
    _locationServices = server.locationServices;
    notifyListeners();
    await _write(() async {
      await _storage.setBool(locationServicesKey, _locationServices);
      await _storeChangedAt();
    });
    return true;
  }

  void _stamp() {
    _changedAt = _clock().toUtc();
    _changeSerial++;
  }

  Future<void> _storeChangedAt() =>
      _storage.setString(changedAtKey, _changedAt!.toIso8601String());

  /// Clears the stored values and returns them to their defaults.
  Future<void> reset() async {
    _locationServicesChanged = true;
    _locationServices = true;
    _stamp();
    notifyListeners();
    await _write(() async {
      await _storage.remove(locationServicesKey);
      await _storeChangedAt();
    });
  }

  /// Forgets the stored value and change time, returning to the defaults.
  /// This is not a change to send to an account, so the serial stays.
  Future<void> clear() async {
    _locationServicesChanged = true;
    _locationServices = true;
    _changedAt = null;
    notifyListeners();
    await _write(() async {
      await _storage.remove(locationServicesKey);
      await _storage.remove(changedAtKey);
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
