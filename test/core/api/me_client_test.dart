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

  group('deleteAccount', () {
    Future<(DeleteResult, List<http.Request>)> run(
      List<int> answers, {
      bool signedIn = true,
      bool throws = false,
    }) async {
      final auth = signedIn ? await _signedIn() : FakeAuthService();
      final seen = <http.Request>[];
      final me = MeClient(
        auth: auth,
        baseUrl: _base,
        client: MockClient((r) async {
          seen.add(r);
          if (throws) throw http.ClientException('offline');
          return http.Response('', answers[seen.length - 1]);
        }),
      );
      return (await me.deleteAccount(), seen);
    }

    test('204 is deleted, sent as DELETE /v1/me with the token', () async {
      final (result, seen) = await run([204]);
      expect(result, DeleteResult.deleted);
      expect(seen.single.method, 'DELETE');
      expect(seen.single.url.path, '/v1/me');
      expect(seen.single.headers['Authorization'], startsWith('Bearer '));
    });

    test('401 refreshes once and tries again with the new token', () async {
      final (result, seen) = await run([401, 204]);
      expect(result, DeleteResult.deleted);
      expect(seen, hasLength(2));
      expect(
        seen[0].headers['Authorization'],
        isNot(seen[1].headers['Authorization']),
      );
    });

    test('a second 401 is signed out', () async {
      final (result, seen) = await run([401, 401]);
      expect(result, DeleteResult.signedOut);
      expect(seen, hasLength(2));
    });

    test('signed out makes no request', () async {
      final (result, seen) = await run([], signedIn: false);
      expect(result, DeleteResult.signedOut);
      expect(seen, isEmpty);
    });

    test('404, 405, 501 and 503 are unavailable', () async {
      for (final code in [404, 405, 501, 503]) {
        expect(
          (await run([code])).$1,
          DeleteResult.unavailable,
          reason: '$code',
        );
      }
    });

    test('server errors are failed, a missing connection is offline', () async {
      expect((await run([500])).$1, DeleteResult.failed);
      expect((await run([502])).$1, DeleteResult.failed);
      expect((await run([], throws: true)).$1, DeleteResult.offline);
    });
  });
}
