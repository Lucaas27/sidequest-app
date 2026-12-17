import 'dart:async';

import 'package:sidequest/core/auth/auth_service.dart';

/// In-memory AuthService for tests. Set [nextSendResult] or [correctCode]
/// to steer the flow.
class FakeAuthService implements AuthService {
  FakeAuthService({
    this.isAvailable = true,
    this.correctCode = '123456',
    this.nextSendResult = AuthResult.success,
    this.savedSessionEmail,
  });

  @override
  final bool isAvailable;
  final String correctCode;
  AuthResult nextSendResult;

  /// When set, sending a code waits for this to complete (the waiting state).
  Completer<void>? sendGate;
  final String? savedSessionEmail;

  final _controller = StreamController<AuthState>.broadcast();
  AuthState _state = const SignedOut();
  String? _codeSentTo;
  int _tokenCount = 0;

  AuthState get state => _state;
  String? get codeSentTo => _codeSentTo;

  void _set(AuthState s) {
    _state = s;
    _controller.add(s);
  }

  @override
  Stream<AuthState> get authState => Stream.multi((out) {
    out.add(_state);
    final sub = _controller.stream.listen(out.add);
    out.onCancel = sub.cancel;
  });

  @override
  Future<void> restoreSession() async {
    final email = savedSessionEmail;
    if (email != null && _state is SignedOut) {
      _set(SignedIn(email));
    }
  }

  @override
  Future<AuthResult> sendEmailCode(String email) async {
    if (!email.contains('@') || email.startsWith('@') || email.endsWith('@')) {
      return AuthResult.invalidEmail;
    }
    await sendGate?.future;
    if (nextSendResult != AuthResult.success) return nextSendResult;
    _codeSentTo = email;
    return AuthResult.success;
  }

  @override
  Future<AuthResult> verifyEmailCode(String email, String code) async {
    if (_codeSentTo != email || code != correctCode) {
      return AuthResult.wrongCode;
    }
    _codeSentTo = null;
    _tokenCount++;
    _set(SignedIn(email));
    return AuthResult.success;
  }

  @override
  Future<void> signOut() async {
    _set(const SignedOut());
  }

  @override
  Future<String?> currentAccessToken() async =>
      _state is SignedIn ? 'fake-token-$_tokenCount' : null;

  @override
  Future<bool> refreshSession() async {
    if (_state is! SignedIn) return false;
    _tokenCount++;
    return true;
  }
}
