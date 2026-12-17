import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/auth/auth_service.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/profile/presentation/account_section.dart';

import '../../support/fake_auth_service.dart';

Future<void> pump(WidgetTester tester, AuthService auth) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: AccountSection(authService: auth),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> openSheet(WidgetTester tester) async {
  await tester.tap(find.text('Sign in or create account'));
  await tester.pumpAndSettle();
}

Future<void> sendCodeTo(WidgetTester tester, String email) async {
  await tester.enterText(find.byKey(const Key('email-field')), email);
  await tester.pump();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

Future<void> verify(WidgetTester tester, String code) async {
  await tester.enterText(find.byKey(const Key('code-field')), code);
  await tester.pump();
  await tester.tap(find.text('Verify'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('signed out shows Not signed in and the button', (tester) async {
    await pump(tester, FakeAuthService());
    expect(find.text('Not signed in'), findsOneWidget);
    expect(find.text('Sign in or create account'), findsOneWidget);
  });

  testWidgets('hidden when auth is not available', (tester) async {
    await pump(tester, FakeAuthService(isAvailable: false));
    expect(find.text('Not signed in'), findsNothing);
    expect(find.text('Sign in or create account'), findsNothing);
    await pump(tester, const DisabledAuthService());
    expect(find.text('Account'), findsNothing);
  });

  testWidgets('right code signs in and shows email and Sign out', (
    tester,
  ) async {
    await pump(tester, FakeAuthService());
    await openSheet(tester);
    await sendCodeTo(tester, 'sam@example.com');
    expect(find.text('Enter your code'), findsOneWidget);
    await verify(tester, '123456');
    expect(find.text('sam@example.com'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Not signed in'), findsNothing);
  });

  testWidgets('sign out returns to Not signed in', (tester) async {
    await pump(
      tester,
      FakeAuthService(savedSessionEmail: 'sam@example.com')..restoreSession(),
    );
    await tester.pump();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Not signed in'), findsOneWidget);
  });

  testWidgets('wrong code shows a message and allows another try', (
    tester,
  ) async {
    await pump(tester, FakeAuthService());
    await openSheet(tester);
    await sendCodeTo(tester, 'sam@example.com');
    await verify(tester, '000000');
    expect(find.textContaining('wrong or has expired'), findsOneWidget);
    await verify(tester, '123456');
    expect(find.text('Sign out'), findsOneWidget);
  });

  for (final (result, snippet) in [
    (AuthResult.tooManyRequests, 'Too many tries'),
    (AuthResult.offline, 'No connection'),
  ]) {
    testWidgets('send failure $result shows plain message', (tester) async {
      await pump(tester, FakeAuthService(nextSendResult: result));
      await openSheet(tester);
      await sendCodeTo(tester, 'sam@example.com');
      expect(find.textContaining(snippet), findsOneWidget);
      expect(find.text('Enter your code'), findsNothing);
    });
  }

  testWidgets('bad email shows a message', (tester) async {
    await pump(tester, FakeAuthService());
    await openSheet(tester);
    await sendCodeTo(tester, 'nope');
    expect(find.textContaining('does not look right'), findsOneWidget);
  });

  testWidgets('Resend code appears after 60 seconds', (tester) async {
    await pump(tester, FakeAuthService());
    await openSheet(tester);
    await sendCodeTo(tester, 'sam@example.com');
    expect(find.text('Resend code'), findsNothing);
    await tester.pump(const Duration(seconds: 61));
    expect(find.text('Resend code'), findsOneWidget);
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(find.text('Resend code'), findsNothing);
  });

  testWidgets('golden: signed out and signed in', (tester) async {
    final key = GlobalKey();
    final signedOut = FakeAuthService();
    final signedIn = FakeAuthService(savedSessionEmail: 'sam@example.com');
    await signedIn.restoreSession();
    tester.view.physicalSize = const Size(390, 520);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  AccountSection(authService: signedOut),
                  const SizedBox(height: 24),
                  AccountSection(authService: signedIn),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('goldens/account_section.png'),
    );
  });

  testWidgets('waiting for the code shows a spinner and what is happening', (
    tester,
  ) async {
    final auth = FakeAuthService()..sendGate = Completer<void>();
    await pump(tester, auth);
    await openSheet(tester);
    await tester.enterText(find.byKey(const Key('email-field')), 'a@b.co');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Sending code…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    auth.sendGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Enter your code'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final step in ['email', 'code', 'code with error']) {
    testWidgets('every button is reachable at 375x667 with the keyboard up '
        '($step)', (tester) async {
      final auth = FakeAuthService();
      await pump(tester, auth);
      tester.view.physicalSize = const Size(375, 667);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await openSheet(tester);
      var buttons = ['Continue'];
      if (step != 'email') {
        await sendCodeTo(tester, 'sam@example.com');
        if (step == 'code with error') await verify(tester, '000000');
        await tester.enterText(find.byKey(const Key('code-field')), '123456');
        await tester.pump();
        buttons = ['Verify', 'Use a different email'];
      } else {
        await tester.enterText(find.byKey(const Key('email-field')), 'a@b.co');
        await tester.pump();
      }
      final viewTop = 0.0;
      final viewBottom = 667.0 - 300.0;
      for (final label in buttons) {
        final finder = find.text(label);
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final box = tester.getRect(finder);
        expect(box.top, greaterThanOrEqualTo(viewTop), reason: label);
        expect(box.bottom, lessThanOrEqualTo(viewBottom), reason: label);
        expect(box.left, greaterThanOrEqualTo(0), reason: label);
        expect(box.right, lessThanOrEqualTo(375), reason: label);
      }
    });
  }
}
