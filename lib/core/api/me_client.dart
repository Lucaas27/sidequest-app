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

  Future<http.Response> _get(Uri uri, String token) => _client
      .get(uri, headers: {'Authorization': 'Bearer $token'})
      .timeout(timeout);

  Uri? _uri() {
    final base = Uri.tryParse(baseUrl);
    if (base == null || !base.hasScheme || base.host.isEmpty) return null;
    return base.resolve('/v1/me');
  }
}
