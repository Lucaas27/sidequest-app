import 'package:http/http.dart' as http;

import '../auth/auth_service.dart';

/// What the account route said.
enum MeResult {
  /// The Worker accepted the sign-in.
  signedIn,

  /// Nobody is signed in, or the Worker refused the sign-in even after a refresh.
  signedOut,

  /// The request could not be completed (offline, server error, not set up).
  unavailable,
}

/// How a request to delete the account ended.
enum DeleteResult {
  /// The Worker answered 204: the account and its data are gone.
  deleted,

  /// Nobody is signed in, or the Worker refused the sign-in even after a refresh.
  signedOut,

  /// The Worker cannot do this yet (older version, or not set up).
  unavailable,

  /// The request never got an answer (no connection or it timed out).
  /// Nothing was deleted.
  offline,

  /// The Worker answered with an error. Nothing was deleted as far as we know.
  failed,
}

/// Calls the Worker's private account route. This is the only kind of client
/// that takes an [AuthService] and sends the Bearer header. It never signs in.
class MeClient {
  MeClient({
    required this.auth,
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  final AuthService auth;
  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  Future<MeResult> check() async {
    final token = await auth.currentAccessToken();
    if (token == null) return MeResult.signedOut;
    final uri = _uri();
    if (uri == null) return MeResult.unavailable;

    try {
      var response = await _get(uri, token);
      if (response.statusCode == 401) {
        if (!await auth.refreshSession()) return MeResult.signedOut;
        final fresh = await auth.currentAccessToken();
        if (fresh == null) return MeResult.signedOut;
        response = await _get(uri, fresh);
        if (response.statusCode == 401) return MeResult.signedOut;
      }
      return response.statusCode == 200
          ? MeResult.signedIn
          : MeResult.unavailable;
    } on Exception {
      return MeResult.unavailable;
    }
  }

  /// Asks the Worker to delete the signed-in account. Sends the token, and
  /// tries once more with a fresh one after a 401. Never throws.
  Future<DeleteResult> deleteAccount() async {
    final token = await auth.currentAccessToken();
    if (token == null) return DeleteResult.signedOut;
    final uri = _uri();
    if (uri == null) return DeleteResult.unavailable;

    try {
      var response = await _delete(uri, token);
      if (response.statusCode == 401) {
        if (!await auth.refreshSession()) return DeleteResult.signedOut;
        final fresh = await auth.currentAccessToken();
        if (fresh == null) return DeleteResult.signedOut;
        response = await _delete(uri, fresh);
        if (response.statusCode == 401) return DeleteResult.signedOut;
      }
      return switch (response.statusCode) {
        204 => DeleteResult.deleted,
        404 || 405 || 501 || 503 => DeleteResult.unavailable,
        _ => DeleteResult.failed,
      };
    } on Exception {
      return DeleteResult.offline;
    }
  }

  Future<http.Response> _delete(Uri uri, String token) => _client
      .delete(uri, headers: {'Authorization': 'Bearer $token'})
      .timeout(timeout);

  Future<http.Response> _get(Uri uri, String token) => _client
      .get(uri, headers: {'Authorization': 'Bearer $token'})
      .timeout(timeout);

  Uri? _uri() {
    final base = Uri.tryParse(baseUrl);
    if (base == null || !base.hasScheme || base.host.isEmpty) return null;
    return base.resolve('/v1/me');
  }
}
