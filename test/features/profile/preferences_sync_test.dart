import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/api/sync_client.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';
import 'package:sidequest/features/profile/application/preferences_sync.dart';
import 'package:sidequest/features/profile/application/vibe_defaults_controller.dart';

import '../../support/fake_auth_service.dart';

/// A pretend Worker holding one preferences row; the newer change wins.
class _Server {
  Map<String, Object?>? prefs;
  String? changedAt;
  final requests = <String>[];
  bool offline = false;

  Future<http.Response> handle(http.Request r) async {
    requests.add(r.method);
    if (offline) throw http.ClientException('offline');
    if (r.method == 'PUT') {
      final body = jsonDecode(r.body) as Map;
      final at = body['changedAt'] as String;
      if (changedAt == null ||
          DateTime.parse(at).isAfter(DateTime.parse(changedAt!))) {
        prefs = (body['preferences'] as Map).cast<String, Object?>();
        changedAt = at;
      }
    }
    return http.Response(
      jsonEncode({
        'preferences': prefs,
        if (changedAt != null) 'changedAt': changedAt,
      }),
      200,
    );
  }
}

Map<String, Object?> _prefs({
  bool location = true,
  List<String> moods = const [],
  String currency = 'GBP',
  String unit = 'km',
}) => {
  'locationServices': location,
  'moods': moods,
  'maxPrice': 120,
  'maxDistance': 25,
  'currency': currency,
  'distanceUnit': unit,
};

void main() {
  late _Server server;
  late FakeAuthService auth;
  late DateTime now;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    server = _Server();
    now = DateTime.utc(2026, 12, 17, 10);
    auth = FakeAuthService(savedSessionEmail: 'a@b.test');
  });

  DateTime clock() => now = now.add(const Duration(seconds: 1));

  Future<
    ({PreferencesController p, VibeDefaultsController d, PreferencesSync s})
  >
  phone(WidgetTester tester, {bool signedIn = true}) async {
    final p = PreferencesController(clock: clock);
    final d = VibeDefaultsController(clock: clock);
    final s = PreferencesSync(
      preferences: p,
      defaults: d,
      auth: auth,
      client: SyncClient(
        auth: auth,
        baseUrl: 'https://api.example.test',
        client: MockClient(server.handle),
      ),
    );
    s.start(Future.wait([p.load(), d.load()]));
    if (signedIn) auth.restoreSession();
    await tester.pump(const Duration(seconds: 1));
    return (p: p, d: d, s: s);
  }

  testWidgets('a change goes to the account and returns on a new phone', (
    tester,
  ) async {
    final a = await phone(tester);
    await a.p.setLocationServices(false);
    await a.d.save(const FilterState(moods: {'Outdoors'}, maxPrice: 40));
    await tester.pump(const Duration(seconds: 3));
    expect(server.prefs!['locationServices'], false);
    expect(server.prefs!['moods'], ['Outdoors']);
    expect(server.prefs!['maxPrice'], 40);
    expect(a.s.hasPending, isFalse);
    a.s.dispose();

    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final b = await phone(tester);
    expect(b.p.locationServices, isFalse);
    expect(b.d.state.moods, {'Outdoors'});
    expect(b.d.state.maxPrice, 40);
    b.s.dispose();
  });

  testWidgets('a toggle made before the stored values load is kept', (
    tester,
  ) async {
    await SharedPreferencesAsync().setBool(
      PreferencesController.locationServicesKey,
      true,
    );
    final p = PreferencesController(clock: clock);
    final load = p.load();
    await p.setLocationServices(false);
    await load;
    expect(p.locationServices, isFalse);
  });

  testWidgets('a change made offline is sent when the connection returns', (
    tester,
  ) async {
    final a = await phone(tester);
    server.offline = true;
    await a.p.setLocationServices(false);
    await tester.pump(const Duration(seconds: 3));
    expect(server.prefs, isNull);
    expect(a.s.hasPending, isTrue);
    server.offline = false;
    await tester.pump(const Duration(seconds: 6));
    expect(server.prefs!['locationServices'], false);
    expect(a.s.hasPending, isFalse);
    a.s.dispose();
  });

  testWidgets('a waiting change survives a restart', (tester) async {
    final a = await phone(tester);
    server.offline = true;
    await a.d.save(const FilterState(moods: {'Outdoors'}));
    await tester.pump(const Duration(seconds: 1));
    a.s.dispose();
    server.offline = false;
    final b = await phone(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(server.prefs!['moods'], ['Outdoors']);
    b.s.dispose();
  });

  testWidgets('an older account value does not overwrite a newer change', (
    tester,
  ) async {
    server.prefs = _prefs(location: true, moods: ['Creative']);
    server.changedAt = DateTime.utc(2026, 12, 17, 9).toIso8601String();
    final a = await phone(tester);
    // The first run took the account's value.
    expect(a.d.state.moods, {'Creative'});
    server.offline = true;
    await a.p.setLocationServices(false);
    await a.d.save(const FilterState(moods: {'Outdoors'}));
    server.offline = false;
    server.prefs = _prefs(location: true, moods: ['Creative']);
    server.changedAt = DateTime.utc(2026, 12, 17, 9, 30).toIso8601String();
    await tester.pump(const Duration(seconds: 10));
    expect(a.p.locationServices, isFalse);
    expect(a.d.state.moods, {'Outdoors'});
    expect(server.prefs!['moods'], ['Outdoors']);
    a.s.dispose();
  });

  testWidgets('money and distance from another market are not taken', (
    tester,
  ) async {
    server.prefs = {
      ..._prefs(moods: ['Creative'], currency: 'USD', unit: 'mi'),
      'maxPrice': 500,
      'maxDistance': 90,
    };
    server.changedAt = DateTime.utc(2026, 12, 17, 9).toIso8601String();
    final a = await phone(tester);
    expect(a.d.state.moods, {'Creative'});
    expect(a.d.state.maxPrice, const FilterState().maxPrice);
    expect(a.d.state.maxDistance, const FilterState().maxDistance);
    a.s.dispose();
  });

  testWidgets('signed out, nothing is sent', (tester) async {
    final a = await phone(tester, signedIn: false);
    await a.p.setLocationServices(false);
    a.s.resume();
    await tester.pump(const Duration(minutes: 5));
    expect(server.requests, isEmpty);
    expect(a.p.locationServices, isFalse);
    a.s.dispose();
  });

  testWidgets('a failed sync is tried again with growing waits', (
    tester,
  ) async {
    final a = await phone(tester);
    server.offline = true;
    server.requests.clear();
    await a.p.setLocationServices(false);
    await tester.pump(const Duration(seconds: 3));
    expect(server.requests.length, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(server.requests.length, 2);
    await tester.pump(const Duration(seconds: 20));
    expect(server.requests.length, 2);
    server.offline = false;
    await tester.pump(const Duration(seconds: 12));
    expect(server.prefs!['locationServices'], false);
    a.s.dispose();
  });
}
