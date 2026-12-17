import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/config/app_config.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/core/wording/feedback_wording.dart';
import 'package:sidequest/features/discovery/presentation/host_site_launcher.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

class _Launcher implements HostSiteLauncher {
  _Launcher({this.result = true});
  final bool result;
  final opened = <Uri>[];
  @override
  Future<bool> openExternal(Uri uri) async {
    opened.add(uri);
    return result;
  }
}

AppConfig _config(String email) =>
    AppConfig(activitySource: ActivitySource.sample, feedbackEmail: email);

Future<void> _openProfile(
  WidgetTester tester,
  String email,
  HostSiteLauncher launcher,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: AppShell(
        feedbackUri: _config(email).feedbackUri,
        linkLauncher: launcher,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('Profile'));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  test('only a plain email address gives a mailto link', () {
    for (final bad in [
      '',
      '  ',
      'nobody',
      'a b@example.com',
      'a@@example.com',
      'a@b@example.com',
      'a@example',
      'a@example.com?cc=x@example.com',
      'a@example.com&bcc=x',
      'mailto:a@example.com',
    ]) {
      expect(_config(bad).feedbackUri, isNull, reason: bad);
    }
    final uri = _config(' team@example.com ').feedbackUri!;
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'team@example.com');
    expect(uri.queryParameters['subject'], FeedbackWording.subject);
    expect(uri.queryParameters['body'], FeedbackWording.body);
    expect(uri.queryParameters.keys, {'subject', 'body'});
  });

  test('the draft body asks questions and holds no personal details', () {
    expect(FeedbackWording.body, contains('What happened?'));
    expect(FeedbackWording.body, contains('What did you expect?'));
    expect(FeedbackWording.body.toLowerCase(), isNot(contains('device')));
    expect(FeedbackWording.body.toLowerCase(), isNot(contains('location')));
  });

  testWidgets('hides the row without an address', (tester) async {
    await _openProfile(tester, '', _Launcher());
    expect(find.text('Delete my data'), findsOneWidget);
    expect(find.text('Feedback'), findsNothing);
  });

  testWidgets('hides the row for something that is not an email', (
    tester,
  ) async {
    await _openProfile(tester, 'not an email', _Launcher());
    expect(find.text('Feedback'), findsNothing);
  });

  testWidgets('shows the row and opens a mailto draft', (tester) async {
    final launcher = _Launcher();
    await _openProfile(tester, 'team@example.com', launcher);
    expect(find.text('Feedback'), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedback')));
    await tester.pump();
    expect(launcher.opened, hasLength(1));
    final uri = launcher.opened.single;
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'team@example.com');
    expect(uri.queryParameters['subject'], FeedbackWording.subject);
  });

  testWidgets('says so when the email app cannot open', (tester) async {
    await _openProfile(tester, 'team@example.com', _Launcher(result: false));
    await tester.tap(find.byKey(const Key('feedback')));
    await tester.pump();
    expect(find.text(FeedbackWording.couldNotOpen), findsOneWidget);
  });
}
