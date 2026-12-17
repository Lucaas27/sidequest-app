import 'dart:async';

import '../../../core/api/sync_client.dart';
import '../../../core/auth/auth_service.dart';
import 'saved_controller.dart';

/// Copies saved spots to the signed-in account and back.
///
/// A run sends every pending change, then reads the account's list and merges
/// it (the newer change wins for each spot), then marks the sent changes as
/// done. It runs after the list loads, on sign-in, on app resume and shortly
/// after each change. After a failure it tries again after the delays in
/// [backoff], then waits for the next resume or change. It does nothing while
/// signed out or when there is no client.
class SavedSync {
  SavedSync({
    required this.saved,
    required this.auth,
    required this.client,
    this.debounce = const Duration(seconds: 2),
    this.backoff = const [
      Duration(seconds: 5),
      Duration(seconds: 30),
      Duration(minutes: 2),
    ],
  });

  final SavedController saved;
  final AuthService auth;
  final SyncClient? client;
  final Duration debounce;
  final List<Duration> backoff;

  StreamSubscription<AuthState>? _authSub;
  Timer? _timer;
  Future<void> _ready = Future.value();
  bool _signedIn = false;
  bool _running = false;
  bool _disposed = false;
  bool _unavailable = false;
  int _attempt = 0;
  final Set<String> _rejected = {};

  /// Starts listening. Runs wait for [ready] (the saved list's load).
  void start(Future<void> ready) {
    if (client == null || _authSub != null) return;
    _ready = ready;
    saved.addListener(_onSavedChanged);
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

  void _onSavedChanged() {
    if (_running || !_signedIn || _unavailable || !saved.hasPending) return;
    _schedule(debounce);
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
        if (_hasNewPending()) _schedule(debounce);
      case SyncStatus.failed:
        if (_attempt < backoff.length) _schedule(backoff[_attempt++]);
      case SyncStatus.unavailable:
        _unavailable = true;
      case SyncStatus.signedOut:
      case SyncStatus.rejected:
        break;
    }
  }

  bool _hasNewPending() => saved.pendingChanges.any(
    (c) => !_rejected.contains('${c.id}@${c.changedAt.millisecondsSinceEpoch}'),
  );

  Future<SyncStatus> _cycle() async {
    final api = client!;
    saved.trackUntracked();
    for (final change in saved.pendingChanges) {
      final key = '${change.id}@${change.changedAt.millisecondsSinceEpoch}';
      if (_rejected.contains(key)) continue;
      final SyncResponse<SavedChange> r;
      if (change.removed) {
        r = await api.remove(change.id, change.changedAt);
      } else if (change.snapshot != null) {
        r = await api.save(change.id, change.snapshot!, change.changedAt);
      } else {
        continue;
      }
      if (r.status == SyncStatus.rejected) {
        _rejected.add(key);
        continue;
      }
      if (r.status != SyncStatus.ok) return r.status;
      saved.markSynced(change.id, change.changedAt);
      // The stored item is newer when the account already had a later change.
      saved.merge([r.value!]);
    }
    final list = await api.list();
    if (list.status != SyncStatus.ok) return list.status;
    saved.merge(list.value!);
    return SyncStatus.ok;
  }

  /// Stops waiting timers and forgets earlier failures. Used after the
  /// phone's data is cleared, when there is nothing left to send.
  void stop() {
    _timer?.cancel();
    _attempt = 0;
    _rejected.clear();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _authSub?.cancel();
    saved.removeListener(_onSavedChanged);
  }
}
