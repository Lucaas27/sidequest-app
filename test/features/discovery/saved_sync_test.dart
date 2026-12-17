import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/api/sync_client.dart';
import 'package:sidequest/features/activities/data/activity_snapshot.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/discovery/application/saved_sync.dart';

import '../../support/fake_auth_service.dart';

const _base = 'https://api.example.test';

/// A pretend Worker: keeps rows by id, newer change wins, can go offline or
/// answer with a fixed status.
class _Server {
  final rows = <String, Map<String, Object?>>{};
  final requests = <String>[];
  bool offline = false;
  int? status;

  Future<http.Response> handle(http.Request r) async {
    requests.add('${r.method} ${r.url.path}');
    if (offline) throw http.ClientException('offline');
    if (status != null) return http.Response('', status!);
    if (r.method == 'GET') {
      return http.Response(jsonEncode({'items': rows.values.toList()}), 200);
    }
    final id = Uri.decodeComponent(r.url.pathSegments.last);
    final body = jsonDecode(r.body) as Map;
    final at = body['changedAt'] as String;
    final old = rows[id];
    if (old == null ||
        DateTime.parse(at)
            .isAfter(DateTime.parse(old['changedAt']! as String))) {
      rows[id] = {
        'id': id,
        'snapshot': r.method == 'PUT' ? body['snapshot'] : null,
        'removed': r.method == 'DELETE',
        'changedAt': at,
      };
    }
    return http.Response(jsonEncode(rows[id]), 200);
  }
}

void main() {
  late List<Activity> spots;
  late _Server server;
  late DateTime now;
  late FakeAuthService auth;

  setUp(() async {
    spots = await const SampleActivityRepository().getActivities();
    server = _Server();
    now = DateTime.utc(2026, 12, 17, 10);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    auth = FakeAuthService(savedSessionEmail: 'a@b.test');
  });

  SavedController phone() =>
      SavedController(clock: () => now = now.add(const Duration(seconds: 1)));

  SyncClient client() =>
      SyncClient(auth: auth, baseUrl: _base, client: MockClient(server.handle));

  SavedSync sync(SavedController saved, {SyncClient? c}) => SavedSync(
    saved: saved,
    auth: auth,
    client: c ?? client(),
    debounce: const Duration(seconds: 2),
  );

  testWidgets(
    'a saved spot goes to the account and comes back on a new phone',
    (tester) async {
      final async = _Time(tester);
      final a = phone()..load();
      final s = sync(a)..start(a.load());
      await async.elapse(Duration.zero);
      auth.restoreSession();
      await async.elapse(const Duration(seconds: 1));
      a.toggle(spots[0]);
      await async.elapse(const Duration(seconds: 3));
      expect(server.rows[spots[0].id]?['removed'], false);
      expect(a.pendingChanges, isEmpty);
      s.dispose();

      // A fresh install: empty storage, same account.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final b = phone();
      final s2 = sync(b)..start(b.load());
      await async.elapse(const Duration(seconds: 1));
      expect(b.saved.map((x) => x.id), [spots[0].id]);
      s2.dispose();
    },
  );

  testWidgets('a removal made offline is sent when the connection returns', (
    tester,
  ) async {
    final async = _Time(tester);
    auth.restoreSession();
    final a = phone();
    final s = sync(a)..start(a.load());
    await async.elapse(const Duration(seconds: 1));
    a.toggle(spots[0]);
    await async.elapse(const Duration(seconds: 3));
    server.offline = true;
    a.remove(spots[0].id);
    await async.elapse(const Duration(seconds: 3));
    expect(server.rows[spots[0].id]?['removed'], false);
    expect(a.pendingChanges.single.removed, isTrue);
    server.offline = false;
    await async.elapse(const Duration(seconds: 6));
    expect(server.rows[spots[0].id]?['removed'], true);
    expect(a.pendingChanges, isEmpty);
    s.dispose();
  });

  testWidgets('offline saves stay pending across a restart and go up later', (
    tester,
  ) async {
    final async = _Time(tester);
    auth.restoreSession();
    server.offline = true;
    final a = phone();
    final s = sync(a)..start(a.load());
    await async.elapse(const Duration(seconds: 1));
    a.toggle(spots[0]);
    await async.elapse(const Duration(seconds: 3));
    expect(a.saved.map((x) => x.id), [spots[0].id]);
    expect(a.hasPending, isTrue);
    s.dispose();

    // The app is closed and opened again, still offline.
    final b = phone();
    final s2 = sync(b)..start(b.load());
    await async.elapse(const Duration(seconds: 1));
    expect(b.saved.map((x) => x.id), [spots[0].id]);
    expect(b.hasPending, isTrue);
    server.offline = false;
    s2.resume();
    await async.elapse(const Duration(seconds: 1));
    expect(server.rows[spots[0].id]?['removed'], false);
    expect(b.hasPending, isFalse);
    s2.dispose();
  });

  testWidgets('a failed sync is tried again by itself, with growing waits', (
    tester,
  ) async {
    final async = _Time(tester);
    auth.restoreSession();
    final a = phone();
    final s = sync(a)..start(a.load());
    await async.elapse(const Duration(seconds: 1));
    server.offline = true;
    server.requests.clear();
    a.toggle(spots[0]);
    await async.elapse(const Duration(seconds: 3));
    final first = server.requests.length;
    expect(first, 1);
    await async.elapse(const Duration(seconds: 5));
    expect(server.requests.length, 2); // after 5 s
    await async.elapse(const Duration(seconds: 20));
    expect(server.requests.length, 2); // 30 s not yet over
    server.offline = false;
    await async.elapse(const Duration(seconds: 12));
    expect(server.rows[spots[0].id]?['removed'], false);
    expect(a.pendingChanges, isEmpty);
    s.dispose();
  });

  testWidgets('stops after the last wait and tries again on resume', (
    tester,
  ) async {
    final async = _Time(tester);
    auth.restoreSession();
    final a = phone();
    final s = sync(a)..start(a.load());
    await async.elapse(const Duration(seconds: 1));
    server.offline = true;
    server.requests.clear();
    a.toggle(spots[0]);
    await async.elapse(const Duration(minutes: 10));
    final n = server.requests.length;
    expect(n, 4); // first try plus three waits
    await async.elapse(const Duration(minutes: 10));
    expect(server.requests.length, n);
    server.offline = false;
    s.resume();
    await async.elapse(const Duration(seconds: 1));
    expect(server.rows[spots[0].id]?['removed'], false);
    s.dispose();
  });

  testWidgets('an older account list cannot bring back a removed spot', (
    tester,
  ) async {
    final async = _Time(tester);
    auth.restoreSession();
    server.rows[spots[0].id] = {
      'id': spots[0].id,
      'snapshot': activityToJson(spots[0]),
      'removed': false,
      'changedAt': DateTime.utc(2026, 12, 17, 9).toIso8601String(),
    };
    final a = phone();
    final s = sync(a)..start(a.load());
    await async.elapse(const Duration(seconds: 1));
    expect(a.isSaved(spots[0].id), isTrue);
    server.offline = true;
    a.remove(spots[0].id);
    await async.elapse(const Duration(seconds: 3));
    server.offline = false;
    await async.elapse(const Duration(seconds: 10));
    expect(a.isSaved(spots[0].id), isFalse);
    expect(server.rows[spots[0].id]?['removed'], true);
    s.dispose();
  });

  testWidgets(
    'spots saved while signed out go up on sign-in; sign-out keeps them',
    (tester) async {
      final async = _Time(tester);
      auth = FakeAuthService(savedSessionEmail: 'a@b.test');
      final a = phone();
      final s = sync(a)..start(a.load());
      a.toggle(spots[0]);
      await async.elapse(const Duration(minutes: 1));
      expect(server.requests, isEmpty);
      auth.restoreSession();
      await async.elapse(const Duration(seconds: 1));
      expect(server.rows[spots[0].id]?['removed'], false);
      auth.signOut();
      await async.elapse(const Duration(seconds: 1));
      expect(a.saved.map((x) => x.id), [spots[0].id]);
      s.dispose();
    },
  );

  testWidgets('signed out sends nothing', (tester) async {
    final async = _Time(tester);
    final a = phone();
    final s = sync(a)..start(a.load());
    a.toggle(spots[0]);
    a.remove(spots[0].id);
    s.resume();
    await async.elapse(const Duration(minutes: 10));
    expect(server.requests, isEmpty);
    s.dispose();
  });

  testWidgets('no client means nothing is sent and nothing breaks', (
    tester,
  ) async {
    final async = _Time(tester);
    auth.restoreSession();
    final a = phone();
    final s = SavedSync(saved: a, auth: auth, client: null)..start(a.load());
    a.toggle(spots[0]);
    await async.elapse(const Duration(minutes: 1));
    expect(a.saved, hasLength(1));
    s.dispose();
  });

  for (final code in [404, 501, 503]) {
    testWidgets('answer $code (old Worker) keeps everything local', (
      tester,
    ) async {
      final async = _Time(tester);
      auth.restoreSession();
      server.status = code;
      final a = phone();
      final s = sync(a)..start(a.load());
      await async.elapse(const Duration(seconds: 1));
      a.toggle(spots[0]);
      a.toggle(spots[1]);
      await async.elapse(const Duration(minutes: 5));
      expect(a.saved, hasLength(2));
      expect(a.pendingChanges, hasLength(2));
      // One try, no retry storm.
      expect(server.requests.length, 1);
      s.dispose();
    });
  }

  test('the client sends the Bearer token and refreshes once on 401', () async {
    final seen = <String?>[];
    var calls = 0;
    final c = SyncClient(
      auth: auth,
      baseUrl: _base,
      client: MockClient((r) async {
        seen.add(r.headers['Authorization']);
        return ++calls == 1
            ? http.Response('', 401)
            : http.Response('{"items":[]}', 200);
      }),
    );
    await auth.restoreSession();
    final r = await c.list();
    expect(r.status, SyncStatus.ok);
    expect(seen, ['Bearer fake-token-0', 'Bearer fake-token-1']);
  });

  test('the client gives results, never throws', () async {
    await auth.restoreSession();
    SyncClient with_(Future<http.Response> Function(http.Request) f) =>
        SyncClient(auth: auth, baseUrl: _base, client: MockClient(f));
    expect(
      (await with_((_) async => http.Response('', 500)).list()).status,
      SyncStatus.failed,
    );
    expect(
      (await with_((_) async => http.Response('nope', 200)).list()).status,
      SyncStatus.failed,
    );
    expect(
      (await with_((_) async => http.Response('', 401)).list()).status,
      SyncStatus.signedOut,
    );
    expect(
      (await with_(
        (_) async => http.Response('', 400),
      ).remove('x', DateTime.utc(2026))).status,
      SyncStatus.rejected,
    );
  });
}

/// Moves the test clock forward and lets timers and futures run.
class _Time {
  _Time(this.tester);
  final WidgetTester tester;
  Future<void> elapse(Duration d) => tester.pump(d);
}
