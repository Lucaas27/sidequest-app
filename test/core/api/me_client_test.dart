import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sidequest/core/api/me_client.dart';
import 'package:sidequest/features/activities/data/api_activity_repository.dart';
import 'package:sidequest/features/shell/data/app_update_client.dart';

import '../../support/fake_auth_service.dart';

const _base = 'https://api.example.test';

Future<FakeAuthService> _signedIn() async {
  final auth = FakeAuthService(savedSessionEmail: 'a@b.test');
  await auth.restoreSession();
  return auth;
}

void main() {
  test('sends the Bearer header to /v1/me only', () async {
    final auth = await _signedIn();
    final seen = <http.Request>[];
    final me = MeClient(
      auth: auth,
      baseUrl: _base,
      client: MockClient((r) async {
        seen.add(r);
        return http.Response('{"signedIn":true}', 200);
      }),
    );
    expect(await me.check(), MeResult.signedIn);
    expect(seen, hasLength(1));
    expect(seen.single.url.path, '/v1/me');
    expect(
      seen.single.headers['Authorization'],
      startsWith('Bearer fake-token'),
    );
  });

  test('makes no request when signed out', () async {
    var calls = 0;
    final me = MeClient(
      auth: FakeAuthService(),
      baseUrl: _base,
      client: MockClient((r) async {
        calls++;
        return http.Response('', 200);
      }),
    );
    expect(await me.check(), MeResult.signedOut);
    expect(calls, 0);
  });

  test('refreshes once on 401, retries with the new token', () async {
    final auth = await _signedIn();
    final tokens = <String?>[];
    final me = MeClient(
      auth: auth,
      baseUrl: _base,
      client: MockClient((r) async {
        tokens.add(r.headers['Authorization']);
        return tokens.length == 1
            ? http.Response('', 401)
            : http.Response('{"signedIn":true}', 200);
      }),
    );
    expect(await me.check(), MeResult.signedIn);
    expect(tokens, hasLength(2));
    expect(tokens[0], isNot(tokens[1]));
  });

  test('reports signedOut after a second 401, with one retry only', () async {
    final auth = await _signedIn();
    var calls = 0;
    final me = MeClient(
      auth: auth,
      baseUrl: _base,
      client: MockClient((r) async {
        calls++;
        return http.Response('', 401);
      }),
    );
    expect(await me.check(), MeResult.signedOut);
    expect(calls, 2);
  });

  test('server errors and network failures are unavailable', () async {
    final auth = await _signedIn();
    final err = MeClient(
      auth: auth,
      baseUrl: _base,
      client: MockClient((r) async => http.Response('', 503)),
    );
    expect(await err.check(), MeResult.unavailable);
    final down = MeClient(
      auth: auth,
      baseUrl: _base,
      client: MockClient((r) async => throw http.ClientException('offline')),
    );
    expect(await down.check(), MeResult.unavailable);
  });

  test('public clients send no Authorization header', () async {
    final seen = <http.Request>[];
    final mock = MockClient((r) async {
      seen.add(r);
      if (r.url.path == '/v1/config') {
        return http.Response('{"minBuild":1,"latestBuild":1}', 200);
      }
      return http.Response('{"items":[]}', 200);
    });
    await HttpAppUpdateClient(baseUrl: _base, client: mock).fetch();
    try {
      await ApiActivityRepository(
        baseUrl: _base,
        client: mock,
      ).getActivity('x');
    } on Object {
      // Only the request headers matter here.
    }
    expect(seen, isNotEmpty);
    for (final r in seen) {
      expect(
        r.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
    }
  });
}
