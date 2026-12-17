import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/sync_client.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/market/market.dart';
import 'preferences_controller.dart';
import 'synced_preferences.dart';
import 'vibe_defaults_controller.dart';

/// Copies the location setting and the default moods, budget and distance to
/// the signed-in account and back.
///
/// Same rhythm as saved spots: it runs after the values load, on sign-in, on
/// app resume and shortly after each change, and after a failure it tries
/// again after the delays in [backoff]. A run reads the account's copy and
/// merges it (the newer change wins), then sends the phone's copy when the
/// phone has a change the account lacks. That a change is waiting is stored on
/// the phone, so it survives a restart. Nothing happens while signed out or
/// when there is no client.
class PreferencesSync {
  PreferencesSync({
    required this.preferences,
    required this.defaults,
    required this.auth,
    required this.client,
    SharedPreferencesAsync? storage,
    this.debounce = const Duration(seconds: 2),
    this.backoff = const [
      Duration(seconds: 5),
      Duration(seconds: 30),
      Duration(minutes: 2),
    ],
  }) : _storage = storage ?? SharedPreferencesAsync();

  static const String pendingKey = 'profile.sync.pending';

  final PreferencesController preferences;
  final VibeDefaultsController defaults;
  final AuthService auth;
  final SyncClient? client;
  final Duration debounce;
  final List<Duration> backoff;
  final SharedPreferencesAsync _storage;

  StreamSubscription<AuthState>? _authSub;
  Timer? _timer;
  Future<void> _ready = Future.value();
  bool _signedIn = false;
  bool _running = false;
  bool _disposed = false;
  bool _unavailable = false;
  bool _pending = false;
  int _attempt = 0;
  int _serial = 0;

  /// True while a change waits to go to the account.
  bool get hasPending => _pending;

  int get _currentSerial => preferences.changeSerial + defaults.changeSerial;

  /// Starts listening. Runs wait for [ready] (the controllers' loads).
  void start(Future<void> ready) {
    if (client == null || _authSub != null) return;
    _serial = _currentSerial;
    _ready = ready.then((_) async {
      try {
        _pending = await _storage.getBool(pendingKey) ?? false;
      } catch (_) {}
      // A change made while the stored flag was loading still counts.
      if (_currentSerial != _serial) _markPending();
    });
    preferences.addListener(_onChanged);
    defaults.addListener(_onChanged);
    _authSub = auth.authState.listen((state) {
      _signedIn = state is SignedIn;
      if (_signedIn) {
        _unavailable = false;
        _attempt = 0;
        _schedule(Duration.zero);
      } else {
        _timer?.cancel();
      }
    });
  }

  /// The app came back to the front: try now, even after earlier failures.
  void resume() {
    if (client == null || !_signedIn) return;
    _unavailable = false;
    _attempt = 0;
    _schedule(Duration.zero);
  }

  void _onChanged() {
    if (_currentSerial == _serial) return; // a load or a merge, not a change
    _serial = _currentSerial;
    _markPending();
    if (_running || !_signedIn || _unavailable) return;
    _schedule(debounce);
  }

  void _markPending() {
    _pending = true;
    _storage.setBool(pendingKey, true).catchError((_) {});
  }

  void _clearPending() {
    _pending = false;
    _storage.setBool(pendingKey, false).catchError((_) {});
  }

  void _schedule(Duration delay) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, _run);
  }

  Future<void> _run() async {
    if (_disposed || _running || !_signedIn || client == null) return;
    _running = true;
    SyncStatus status;
    try {
      await _ready;
      status = await _cycle();
    } catch (_) {
      status = SyncStatus.failed;
    } finally {
      _running = false;
    }
    if (_disposed) return;
    switch (status) {
      case SyncStatus.ok:
        _attempt = 0;
        if (_pending) _schedule(debounce);
      case SyncStatus.failed:
        if (_attempt < backoff.length) _schedule(backoff[_attempt++]);
      case SyncStatus.unavailable:
        _unavailable = true;
      case SyncStatus.signedOut:
      case SyncStatus.rejected:
        break;
    }
  }

  DateTime? get _localChangedAt {
    final a = preferences.changedAt;
    final b = defaults.changedAt;
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  SyncedPreferences get _local {
    final s = defaults.state;
    return SyncedPreferences(
      locationServices: preferences.locationServices,
      moods: s.moods.toList(),
      maxPrice: s.maxPrice,
      maxDistance: s.maxDistance,
      currency: launchMarket.currency,
      distanceUnit: launchMarket.distanceUnit.name,
    );
  }

  Future<void> _take(StoredPreferences stored) async {
    await preferences.merge(stored.preferences, stored.changedAt);
    await defaults.merge(stored.preferences, stored.changedAt);
  }

  Future<SyncStatus> _cycle() async {
    final api = client!;
    final read = await api.getPreferences();
    if (read.status != SyncStatus.ok) return read.status;
    final server = read.value;
    if (server != null) await _take(server);
    final at = _localChangedAt;
    final newer =
        at != null && (server == null || at.isAfter(server.changedAt));
    if (!_pending && !newer) return SyncStatus.ok;
    if (at == null) {
      _clearPending();
      return SyncStatus.ok;
    }
    final sentSerial = _currentSerial;
    final sent = await api.putPreferences(_local, at);
    if (sent.status == SyncStatus.rejected) {
      // Trying again with the same values cannot help.
      _clearPending();
      return SyncStatus.rejected;
    }
    if (sent.status != SyncStatus.ok) return sent.status;
    if (sent.value != null) await _take(sent.value!);
    // A change made while the request was out stays pending.
    if (_currentSerial == sentSerial) _clearPending();
    return SyncStatus.ok;
  }

  /// Stops waiting timers and forgets the pending flag, on the phone too.
  /// Used after the phone's data is cleared, so nothing goes to the next
  /// account.
  Future<void> stop() async {
    _timer?.cancel();
    _attempt = 0;
    _pending = false;
    _serial = _currentSerial;
    try {
      await _storage.remove(pendingKey);
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _authSub?.cancel();
    preferences.removeListener(_onChanged);
    defaults.removeListener(_onChanged);
  }
}
