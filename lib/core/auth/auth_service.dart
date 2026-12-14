/// What the app knows about the account right now.
sealed class AuthState {
  const AuthState();
}

class SignedOut extends AuthState {
  const SignedOut();

  @override
  bool operator ==(Object other) => other is SignedOut;

  @override
  int get hashCode => 0;
}

class SignedIn extends AuthState {
  const SignedIn(this.email);

  final String email;

  @override
  bool operator ==(Object other) => other is SignedIn && other.email == email;

  @override
  int get hashCode => email.hashCode;
}

/// Outcome of sending or checking an email code. Failures are results,
/// never exceptions, so screens do not need try/catch.
enum AuthResult { success, invalidEmail, wrongCode, tooManyRequests, offline }

/// Account sign-in behind an interface. Only the Supabase implementation
/// talks to a real service; tests use FakeAuthService.
abstract class AuthService {
  Stream<AuthState> get authState;

  /// False when the build has no Supabase settings.
  bool get isAvailable;

  /// Restores a saved session on start or resume. Never signs in by itself.
  Future<void> restoreSession();

  Future<AuthResult> sendEmailCode(String email);

  Future<AuthResult> verifyEmailCode(String email, String code);

  Future<void> signOut();

  /// The token for private API calls, or null when signed out.
  Future<String?> currentAccessToken();

  /// Gets a fresh token. Returns false when signed out or it failed.
  Future<bool> refreshSession();
}

/// Used when the build has no Supabase settings: always signed out.
class DisabledAuthService implements AuthService {
  const DisabledAuthService();

  @override
  Stream<AuthState> get authState => Stream.value(const SignedOut());

  @override
  bool get isAvailable => false;

  @override
  Future<void> restoreSession() async {}

  @override
  Future<AuthResult> sendEmailCode(String email) async => AuthResult.offline;

  @override
  Future<AuthResult> verifyEmailCode(String email, String code) async =>
      AuthResult.offline;

  @override
  Future<void> signOut() async {}

  @override
  Future<String?> currentAccessToken() async => null;

  @override
  Future<bool> refreshSession() async => false;
}
