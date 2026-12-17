import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/config/app_config.dart';
import 'package:sidequest/core/theme/app_theme.dart';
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

AppConfig _config(String url) =>
    AppConfig(activitySource: ActivitySource.sample, privacyPolicyUrl: url);

Future<void> _openProfile(
  WidgetTester tester,
  String url,
  HostSiteLauncher launcher,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: AppShell(
        privacyPolicyUri: _config(url).privacyPolicyUri,
        linkLauncher: launcher,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('Profile'));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  test('only a plain https address counts', () {
    expect(_config('').privacyPolicyUri, isNull);
    expect(_config('  ').privacyPolicyUri, isNull);
    expect(_config('http://example.com/privacy/').privacyPolicyUri, isNull);
    expect(_config('example.com/privacy/').privacyPolicyUri, isNull);
    expect(_config('javascript:alert(1)').privacyPolicyUri, isNull);
    expect(_config('https://u:p@example.com/').privacyPolicyUri, isNull);
    expect(
      _config('https://example.com/privacy/').privacyPolicyUri,
      Uri.parse('https://example.com/privacy/'),
    );
  });

  testWidgets('shows the row and opens the address', (tester) async {
    final launcher = _Launcher();
    await _openProfile(tester, 'https://example.com/privacy/', launcher);
    expect(find.text('Privacy policy'), findsOneWidget);
    await tester.tap(find.byKey(const Key('privacyPolicy')));
    await tester.pump();
    expect(launcher.opened, [Uri.parse('https://example.com/privacy/')]);
  });

  testWidgets('says so when the page cannot open', (tester) async {
    await _openProfile(
      tester,
      'https://example.com/privacy/',
      _Launcher(result: false),
    );
    await tester.tap(find.byKey(const Key('privacyPolicy')));
    await tester.pump();
    expect(find.text('Could not open the privacy policy.'), findsOneWidget);
  });

  testWidgets('hides the row with no address', (tester) async {
    await _openProfile(tester, '', _Launcher());
    expect(find.text('Delete my data'), findsOneWidget);
    expect(find.text('Privacy policy'), findsNothing);
  });

  testWidgets('hides the row for an address that is not https', (tester) async {
    await _openProfile(tester, 'http://example.com/privacy/', _Launcher());
    expect(find.text('Delete my data'), findsOneWidget);
    expect(find.text('Privacy policy'), findsNothing);
  });
}
