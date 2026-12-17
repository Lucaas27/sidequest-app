import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the welcome page has been shown, on this phone only.
class OnboardingController extends ChangeNotifier {
  OnboardingController({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();

  static const String seenKey = 'onboarding.seen';

  static const String locationExplainedKey = 'onboarding.locationExplained';

  final SharedPreferencesAsync _storage;

  bool _loaded = false;
  bool _seen = false;
  bool _locationExplained = false;

  /// True once the stored value has been read.
  bool get loaded => _loaded;

  /// True when the welcome should not be shown. Only meaningful once [loaded].
  bool get seen => _seen;

  /// True once the person has answered the location explanation.
  bool get locationExplained => _locationExplained;

  /// Reads the flag. If the read fails, the welcome is skipped rather than
  /// blocking the app.
  Future<void> load() async {
    try {
      _seen = await _storage.getBool(seenKey) ?? false;
      _locationExplained =
          await _storage.getBool(locationExplainedKey) ?? false;
    } catch (_) {
      _seen = true;
      _locationExplained = true;
    }
    _loaded = true;
    notifyListeners();
  }

  /// Marks the welcome as done, so it does not show again.
  Future<void> markSeen() async {
    _seen = true;
    _loaded = true;
    notifyListeners();
    try {
      await _storage.setBool(seenKey, true);
    } catch (_) {
      // The welcome may show once more on the next launch.
    }
  }

  /// Remembers that the location explanation was answered.
  Future<void> markLocationExplained() async {
    _locationExplained = true;
    try {
      await _storage.setBool(locationExplainedKey, true);
    } catch (_) {}
  }

  /// Removes the stored flag so the next launch shows the welcome again. The
  /// open session keeps going without showing it.
  Future<void> clear() async {
    try {
      await _storage.remove(seenKey);
      await _storage.remove(locationExplainedKey);
    } catch (_) {}
  }
}
