import 'package:supabase_flutter/supabase_flutter.dart';

/// Creates and restores an anonymous Supabase session when project config is
/// present. Sample builds deliberately do not initialize an auth client.
class GuestAuth {
  GuestAuth(this._client);

  final SupabaseClient _client;

  /// Starts automatic guest sign-in without blocking the first app frame.
  Future<void> ensureGuestSession() async {
    try {
      await accessToken();
    } on Object {
      // Keep the app usable during a temporary auth outage; API access retries
      // session creation when the user later needs a personal route.
    }
  }

  Future<String?> accessToken() async {
    var session = _client.auth.currentSession;
    if (session == null) {
      final response = await _client.auth.signInAnonymously();
      session = response.session;
    }
    return session?.accessToken;
  }
}
