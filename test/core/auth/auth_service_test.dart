import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/core/auth/auth_service.dart';

import '../../support/fake_auth_service.dart';

void main() {
  group('FakeAuthService', () {
    test('starts signed out', () async {
      final auth = FakeAuthService();
      expect(await auth.authState.first, const SignedOut());
      expect(await auth.currentAccessToken(), isNull);
      expect(await auth.refreshSession(), isFalse);
    });

    test('sends a code, then signs in with the right one', () async {
      final auth = FakeAuthService();
      expect(await auth.sendEmailCode('a@b.com'), AuthResult.success);
      expect(auth.codeSentTo, 'a@b.com');
      expect(
        await auth.verifyEmailCode('a@b.com', '123456'),
        AuthResult.success,
      );
      expect(auth.state, const SignedIn('a@b.com'));
      expect(await auth.currentAccessToken(), isNotNull);
      expect(await auth.refreshSession(), isTrue);
    });

    test('wrong code stays signed out', () async {
      final auth = FakeAuthService();
      await auth.sendEmailCode('a@b.com');
      expect(
        await auth.verifyEmailCode('a@b.com', '000000'),
        AuthResult.wrongCode,
      );
      expect(auth.state, const SignedOut());
    });

    test('code without a send is wrong', () async {
      final auth = FakeAuthService();
      expect(
        await auth.verifyEmailCode('a@b.com', '123456'),
        AuthResult.wrongCode,
      );
    });

    test('bad email, rate limit and offline are results', () async {
      final auth = FakeAuthService();
      expect(await auth.sendEmailCode('nope'), AuthResult.invalidEmail);
      auth.nextSendResult = AuthResult.tooManyRequests;
      expect(await auth.sendEmailCode('a@b.com'), AuthResult.tooManyRequests);
      auth.nextSendResult = AuthResult.offline;
      expect(await auth.sendEmailCode('a@b.com'), AuthResult.offline);
    });

    test('sign out clears the account and token', () async {
      final auth = FakeAuthService(savedSessionEmail: 'a@b.com');
      await auth.restoreSession();
      expect(auth.state, const SignedIn('a@b.com'));
      await auth.signOut();
      expect(auth.state, const SignedOut());
      expect(await auth.currentAccessToken(), isNull);
    });

    test('authState emits changes', () async {
      final auth = FakeAuthService();
      final states = <AuthState>[];
      final sub = auth.authState.listen(states.add);
      await auth.sendEmailCode('a@b.com');
      await auth.verifyEmailCode('a@b.com', '123456');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(states, [const SignedOut(), const SignedIn('a@b.com')]);
    });
  });

  group('DisabledAuthService', () {
    test('is unavailable and always signed out', () async {
      const auth = DisabledAuthService();
      expect(auth.isAvailable, isFalse);
      expect(await auth.authState.first, const SignedOut());
      expect(await auth.sendEmailCode('a@b.com'), AuthResult.offline);
      expect(await auth.currentAccessToken(), isNull);
    });
  });
}
