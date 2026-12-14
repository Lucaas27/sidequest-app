import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'auth_service.dart';

/// Email-code sign-in backed by Supabase. Only this file and main.dart
/// import supabase_flutter.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);

  final GoTrueClient _client;

  /// Uses the client set up by `Supabase.initialize`.
  factory SupabaseAuthService.fromInstance() =>
      SupabaseAuthService(Supabase.instance.client.auth);

  AuthState _stateFor(Session? session) {
    final email = session?.user.email;
    if (session == null || email == null || email.isEmpty) {
      return const SignedOut();
    }
    return SignedIn(email);
  }

  @override
  Stream<AuthState> get authState async* {
    yield _stateFor(_client.currentSession);
    yield* _client.onAuthStateChange.map((e) => _stateFor(e.session));
  }

  @override
  bool get isAvailable => true;

  @override
  Future<void> restoreSession() async {
    try {
      // The saved session is loaded by Supabase.initialize. Here we only
      // renew it when it has run out; we never sign in.
      final session = _client.currentSession;
      if (session != null && session.isExpired) {
        await _client.refreshSession();
      }
    } catch (_) {
      // Stay signed out; the app works without an account.
    }
  }

  @override
  Future<AuthResult> sendEmailCode(String email) async {
    try {
      await _client.signInWithOtp(email: email.trim(), shouldCreateUser: true);
      return AuthResult.success;
    } on AuthException catch (e) {
      return _mapError(e, wrongCode: AuthResult.invalidEmail);
    } catch (_) {
      return AuthResult.offline;
    }
  }

  @override
  Future<AuthResult> verifyEmailCode(String email, String code) async {
    try {
      await _client.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: OtpType.email,
      );
      return AuthResult.success;
    } on AuthException catch (e) {
      return _mapError(e, wrongCode: AuthResult.wrongCode);
    } catch (_) {
      return AuthResult.offline;
    }
  }

  AuthResult _mapError(AuthException e, {required AuthResult wrongCode}) {
    final status = int.tryParse(e.statusCode ?? '');
    final code = e.code ?? '';
    if (status == 429 || code.contains('rate_limit')) {
      return AuthResult.tooManyRequests;
    }
    if (e is AuthRetryableFetchException || (status != null && status >= 500)) {
      return AuthResult.offline;
    }
    if (code == 'email_address_invalid' || code == 'validation_failed') {
      return AuthResult.invalidEmail;
    }
    return wrongCode;
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.signOut();
    } catch (_) {
      // Clear the local session even if the server could not be reached.
      try {
        await _client.signOut(scope: SignOutScope.local);
      } catch (_) {}
    }
  }

  @override
  Future<String?> currentAccessToken() async {
    final session = _client.currentSession;
    if (session == null) return null;
    if (session.isExpired && !await refreshSession()) return null;
    return _client.currentSession?.accessToken;
  }

  @override
  Future<bool> refreshSession() async {
    if (_client.currentSession == null) return false;
    try {
      final res = await _client.refreshSession();
      return res.session != null;
    } catch (_) {
      return false;
    }
  }
}
