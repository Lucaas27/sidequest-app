import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/discovery/application/saved_controller.dart';
import '../../features/profile/application/synced_preferences.dart';
import '../auth/auth_service.dart';

/// How one sync call ended. Nothing here is thrown.
enum SyncStatus {
  /// The Worker accepted it.
  ok,

  /// Nobody is signed in, or the Worker refused the token even after a refresh.
  signedOut,

  /// The Worker has no sync (old version, or not set up). Stay local.
  unavailable,

  /// The Worker refused this one change (for example it is too large). Trying
  /// again will not help.
  rejected,

  /// Offline, timed out or a server error. Try again later.
  failed,
}

class SyncResponse<T> {
  const SyncResponse(this.status, [this.value]);

  final SyncStatus status;
  final T? value;
}

/// Calls the Worker's saved-spot and preferences routes with the signed-in person's token.
/// Like [MeClient] it never signs in, and it never throws.
class SyncClient {
  SyncClient({
    required this.auth,
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  final AuthService auth;
  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  /// Every saved spot of the account, removal markers included.
  Future<SyncResponse<List<SavedChange>>> list() async {
    final r = await _send('GET', '/v1/me/saved');
    if (r.status != SyncStatus.ok) return SyncResponse(r.status);
    try {
      final items = (jsonDecode(r.value!) as Map)['items'] as List;
      return SyncResponse(SyncStatus.ok, [
        for (final i in items) _item((i as Map).cast<String, Object?>()),
      ]);
    } catch (_) {
      return const SyncResponse(SyncStatus.failed);
    }
  }

  /// Saves one spot. The answer is the stored item, which may be newer.
  Future<SyncResponse<SavedChange>> save(
    String id,
    Map<String, Object?> snapshot,
    DateTime changedAt,
  ) => _change('PUT', id, {
    'snapshot': snapshot,
    'changedAt': changedAt.toUtc().toIso8601String(),
  });

  /// Removes one spot. The account keeps a removal marker.
  Future<SyncResponse<SavedChange>> remove(String id, DateTime changedAt) =>
      _change('DELETE', id, {'changedAt': changedAt.toUtc().toIso8601String()});

  Future<SyncResponse<SavedChange>> _change(
    String method,
    String id,
    Map<String, Object?> body,
  ) async {
    final r = await _send(
      method,
      '/v1/me/saved/${Uri.encodeComponent(id)}',
      body: jsonEncode(body),
    );
    if (r.status != SyncStatus.ok) return SyncResponse(r.status);
    try {
      return SyncResponse(
        SyncStatus.ok,
        _item((jsonDecode(r.value!) as Map).cast<String, Object?>()),
      );
    } catch (_) {
      return const SyncResponse(SyncStatus.failed);
    }
  }

  /// The account's preferences. The value is null when none were stored yet.
  Future<SyncResponse<StoredPreferences?>> getPreferences() async {
    final r = await _send('GET', '/v1/me/preferences');
    return _stored(r);
  }

  /// Replaces the account's preferences. A change older than the stored one
  /// is ignored, and the answer is the stored preferences.
  Future<SyncResponse<StoredPreferences?>> putPreferences(
    SyncedPreferences preferences,
    DateTime changedAt,
  ) async {
    final r = await _send(
      'PUT',
      '/v1/me/preferences',
      body: jsonEncode({
        'preferences': preferences.toJson(),
        'changedAt': changedAt.toUtc().toIso8601String(),
      }),
    );
    return _stored(r);
  }

  SyncResponse<StoredPreferences?> _stored(SyncResponse<String> r) {
    if (r.status != SyncStatus.ok) return SyncResponse(r.status);
    try {
      final m = (jsonDecode(r.value!) as Map).cast<String, Object?>();
      final p = m['preferences'];
      if (p == null) return const SyncResponse(SyncStatus.ok);
      return SyncResponse(
        SyncStatus.ok,
        StoredPreferences(
          SyncedPreferences.fromJson((p as Map).cast<String, Object?>()),
          DateTime.parse(m['changedAt']! as String).toUtc(),
        ),
      );
    } catch (_) {
      return const SyncResponse(SyncStatus.failed);
    }
  }

  static SavedChange _item(Map<String, Object?> m) => SavedChange(
    id: m['id']! as String,
    changedAt: DateTime.parse(m['changedAt']! as String).toUtc(),
    removed: m['removed'] == true,
    snapshot: (m['snapshot'] as Map?)?.cast<String, Object?>(),
  );

  Future<SyncResponse<String>> _send(
    String method,
    String path, {
    String? body,
  }) async {
    final token = await auth.currentAccessToken();
    if (token == null) return const SyncResponse(SyncStatus.signedOut);
    final base = Uri.tryParse(baseUrl);
    if (base == null || !base.hasScheme || base.host.isEmpty) {
      return const SyncResponse(SyncStatus.unavailable);
    }
    final uri = base.resolve(path);
    try {
      var response = await _request(method, uri, token, body);
      if (response.statusCode == 401) {
        if (!await auth.refreshSession()) {
          return const SyncResponse(SyncStatus.signedOut);
        }
        final fresh = await auth.currentAccessToken();
        if (fresh == null) return const SyncResponse(SyncStatus.signedOut);
        response = await _request(method, uri, fresh, body);
        if (response.statusCode == 401) {
          return const SyncResponse(SyncStatus.signedOut);
        }
      }
      final code = response.statusCode;
      if (code == 200) return SyncResponse(SyncStatus.ok, response.body);
      if (code == 404 || code == 501 || code == 503) {
        return const SyncResponse(SyncStatus.unavailable);
      }
      if (code == 400) return const SyncResponse(SyncStatus.rejected);
      return const SyncResponse(SyncStatus.failed);
    } on Exception {
      return const SyncResponse(SyncStatus.failed);
    }
  }

  Future<http.Response> _request(
    String method,
    Uri uri,
    String token,
    String? body,
  ) {
    final request = http.Request(method, uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = body;
    }
    return _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(timeout);
  }
}
