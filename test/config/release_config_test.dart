import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/core/config/app_config.dart';
import 'package:sidequest/main.dart';

/// Checks the release configuration without signing material or keys. Keys live
/// in untracked files: config/staging.json, config/production.json and
/// ios/Flutter/Signing.xcconfig.
const _keys = {
  'ACTIVITY_SOURCE',
  'API_BASE_URL',
  'MAPS_API_KEY',
  'SUPABASE_URL',
  'SUPABASE_PUBLISHABLE_KEY',
};

Map<String, dynamic> _readJson(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  expect(decoded, isA<Map<String, dynamic>>(), reason: path);
  return decoded as Map<String, dynamic>;
}

void main() {
  supabaseConfigTests();
  group('AppConfig defaults', () {
    test('no defines run on sample data', () {
      final config = AppConfig.fromEnvironment();
      expect(config.activitySource, ActivitySource.sample);
      expect(config.apiBaseUrl, isEmpty);
    });

    test('empty ACTIVITY_SOURCE means sample', () {
      expect(ActivitySource.parse(''), ActivitySource.sample);
      expect(ActivitySource.parse('  '), ActivitySource.sample);
      expect(ActivitySource.parse('sample'), ActivitySource.sample);
    });

    test('a source this build cannot load is rejected', () {
      expect(ActivitySource.parse('api'), ActivitySource.api);
      expect(() => ActivitySource.parse('SAMPLE'), throwsArgumentError);
    });
  });

  group('API configuration', () {
    test(
      'requires an HTTPS origin without credentials, path, query or fragment',
      () {
        for (final url in [
          '',
          'not a url',
          'http://example.com',
          'https://',
          'https://user@example.com',
          'https://example.com/path',
          'https://example.com?key=value',
          'https://example.com#fragment',
          ' https://example.com',
        ]) {
          expect(
            AppConfig(
              activitySource: ActivitySource.api,
              apiBaseUrl: url,
            ).configurationError,
            contains('API_BASE_URL'),
            reason: url,
          );
        }
        for (final url in [
          'https://example.com',
          'https://example.com:8443/',
        ]) {
          expect(
            AppConfig(
              activitySource: ActivitySource.api,
              apiBaseUrl: url,
            ).configurationError,
            isNull,
            reason: url,
          );
        }
        expect(
          const AppConfig(activitySource: ActivitySource.sample)
              .configurationError,
          isNull,
        );
      },
    );

    testWidgets(
      'invalid API settings show an actionable error instead of samples',
      (tester) async {
        await tester.pumpWidget(
          const SidequestApp(
            config: AppConfig(activitySource: ActivitySource.api),
          ),
        );
        expect(find.textContaining('Set API_BASE_URL'), findsOneWidget);
        expect(find.text('Could not load activities'), findsNothing);
      },
    );
  });

  group('dart-define files', () {
    test('config/dev.json is tracked with sample data and no key', () {
      final dev = _readJson('config/dev.json');
      expect(dev.keys.toSet(), _keys);
      expect(dev['ACTIVITY_SOURCE'], 'sample');
      expect(dev['MAPS_API_KEY'], isEmpty);
    });

    test('each untracked config has a tracked example with the same keys', () {
      for (final name in ['staging', 'production']) {
        final example = _readJson('config/$name.json.example');
        expect(example.keys.toSet(), _keys, reason: name);
        expect(example['ACTIVITY_SOURCE'], 'api');
        expect(example['API_BASE_URL'], isEmpty);
        expect(example['MAPS_API_KEY'], isEmpty);
      }
    });
  });

  group('untracked signing and config files are git-ignored', () {
    final gitignore = File('.gitignore').readAsLinesSync();

    test('staging and production configs', () {
      expect(
        gitignore,
        containsAll(['/config/staging.json', '/config/production.json']),
      );
    });

    test('personal-team signing file', () {
      expect(gitignore, contains('ios/Flutter/Signing.xcconfig'));
    });

    test('the iOS example files are tracked and hold placeholders only', () {
      final example = File('ios/Flutter/Signing.xcconfig.example')
          .readAsStringSync();
      expect(example, contains('DEVELOPMENT_TEAM = XXXXXXXXXX'));
      expect(example, contains('SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST = NO'));
    });
  });

  group('iOS release settings', () {
    test('export compliance is declared', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        plist,
        contains('<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>'),
      );
    });

    test('push and App Attest entitlements are off by default', () {
      final capabilities = File('ios/Flutter/Capabilities.xcconfig')
          .readAsStringSync();
      expect(
        capabilities,
        contains('SIDEQUEST_TEAM_SUPPORTS_PUSH_APP_ATTEST)'),
      );
      expect(
        capabilities,
        contains('SIDEQUEST_CAPABILITY_ENTITLEMENTS_NO =\n'),
      );
    });
  });
}

void supabaseConfigTests() {
  group('Supabase config', () {
    test('no defines means auth is unavailable', () {
      expect(AppConfig.fromEnvironment().authAvailable, isFalse);
    });

    test('auth needs both url and key', () {
      const a = AppConfig(
        activitySource: ActivitySource.sample,
        supabaseUrl: 'https://x.supabase.co',
      );
      const b = AppConfig(
        activitySource: ActivitySource.sample,
        supabasePublishableKey: 'k',
      );
      const c = AppConfig(
        activitySource: ActivitySource.sample,
        supabaseUrl: 'https://x.supabase.co',
        supabasePublishableKey: 'k',
      );
      expect(a.authAvailable, isFalse);
      expect(b.authAvailable, isFalse);
      expect(c.authAvailable, isTrue);
    });
  });
}
