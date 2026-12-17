import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:sidequest/features/activities/data/api_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';

final item = <String, Object?>{
  'id': 'place:one',
  'kind': 'place',
  'source': 'geoapify',
  'title': 'Park',
  'price': {'kind': 'free', 'from': null, 'to': null, 'currency': 'GBP'},
  'coordinates': {'lat': 51.5, 'lng': -0.1},
  'imageUrl': null,
  'imageCredit': null,
  'startsAt': null,
  'endsAt': null,
  'venue': null,
  'category': 'Outdoors',
  'address': null,
  'openingHours': null,
};
String page(List<Object?> items, {String? cursor}) => jsonEncode({
  'items': items,
  'sources': {},
  'cursor': cursor,
  'attribution': [],
});

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  ApiActivityRepository repo(
    http.Client client, {
    Duration timeout = const Duration(seconds: 8),
  }) => ApiActivityRepository(
    baseUrl: 'https://example.test',
    client: client,
    timeout: timeout,
  );
  test('success, detail and rounded request coordinates', () async {
    final requests = <Uri>[];
    final buildHeaders = <String?>[];
    final r = repo(
      MockClient((request) async {
        requests.add(request.url);
        buildHeaders.add(request.headers['X-App-Build']);
        return http.Response(
          request.url.path.endsWith('activities')
              ? page([item])
              : jsonEncode(item),
          200,
        );
      }),
    );
    final results = await r.search(
      const ActivityQuery(
        location: GeoPoint(latitude: 51.12349, longitude: -0.12356),
      ),
    );
    expect(results.single.title, 'Park');
    expect(results.single.rating, isNull);
    expect(requests.single.queryParameters['lat'], '51.123');
    expect(requests.single.queryParameters['lng'], '-0.124');
    expect((await r.getActivity('place:one'))?.id, 'place:one');
    expect(buildHeaders, everyElement('1'));
  });
  test('detail 404 is a removal, 501 and 503 are not', () async {
    final statuses = {'tm:a': 404, 'b': 501, 'c': 503};
    final r = repo(
      MockClient((request) async {
        final id = Uri.decodeComponent(request.url.pathSegments.last);
        return http.Response('{}', statuses[id]!);
      }),
    );
    expect(await r.getActivity('tm:a'), isNull);
    await expectLater(
      r.getActivity('b'),
      throwsA(isA<ActivityLookupUnsupported>()),
    );
    await expectLater(r.getActivity('c'), throwsA(isNot(isA<Error>())));
  });
  test('an old Worker\'s 404 for a Skiddle event is not a removal', () async {
    final r = repo(MockClient((request) async => http.Response('{}', 404)));
    await expectLater(
      r.getActivity('skiddle:9001'),
      throwsA(isA<ActivityLookupUnsupported>()),
    );
    expect(await r.getActivity('tm:gone'), isNull);
    expect(await r.getActivity('viator:gone'), isNull);
    expect(await r.getActivity('place:geoapify:gone'), isNull);
  });
  test('a 404 for an id from an unknown provider is not a removal', () async {
    final r = repo(MockClient((request) async => http.Response('{}', 404)));
    await expectLater(
      r.getActivity('mystery:1'),
      throwsA(isA<ActivityLookupUnsupported>()),
    );
  });
  test('serializes search filters and UTC date instants', () async {
    Uri? uri;
    final r = repo(
      MockClient((request) async {
        uri = request.url;
        return http.Response(page([]), 200);
      }),
    );
    await r.search(
      ActivityQuery(
        radiusKm: 1.609344,
        maxPrice: 15,
        moods: const {'Cozy night', 'Solo friendly'},
        text: 'art',
        from: DateTime.utc(2026, 12, 11, 3),
        until: DateTime.utc(2026, 12, 14, 3),
      ),
    );
    expect(uri!.queryParameters, containsPair('radius_mi', '1.0'));
    expect(uri!.queryParameters, containsPair('max_price', '15.0'));
    expect(
      uri!.queryParameters,
      containsPair('moods', 'Cozy night,Solo friendly'),
    );
    expect(uri!.queryParameters, containsPair('q', 'art'));
    expect(
      uri!.queryParameters,
      containsPair('from', '2026-12-11T03:00:00.000Z'),
    );
    expect(
      uri!.queryParameters,
      containsPair('until', '2026-12-14T03:00:00.000Z'),
    );
  });
  testWidgets('category chips keep API events without a category label', (
    t,
  ) async {
    final event = {
      ...item,
      'id': 'tm:event',
      'kind': 'event',
      'source': 'ticketmaster',
      'title': 'A concert',
      'category': null,
    };
    final r = repo(MockClient((_) async => http.Response(page([event]), 200)));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DiscoveryFeed(repository: r)),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('A concert'), findsOneWidget);
    await t.tap(find.byKey(const Key('category-Creative')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('A concert'), findsOneWidget);
  });
  test('passes and returns the next page cursor', () async {
    Uri? requested;
    final r = repo(
      MockClient((request) async {
        requested = request.url;
        return http.Response(page([item], cursor: 'next-page'), 200);
      }),
    );

    final result = await r.searchPage(const ActivityQuery(), cursor: 'page-2');

    expect(requested?.queryParameters['cursor'], 'page-2');
    expect(result.items.single.id, 'place:one');
    expect(result.cursor, 'next-page');
  });
  test('empty and malformed items', () async {
    var calls = 0;
    final r = repo(
      MockClient(
        (_) async => http.Response(
          page(
            calls++ == 0
                ? []
                : [
                    item,
                    {'id': 1},
                  ],
          ),
          200,
        ),
      ),
    );
    expect(await r.getActivities(), isEmpty);
    expect((await r.getActivities()).single.id, 'place:one');
  });
  test('timeout retries once and succeeds', () async {
    var calls = 0;
    final r = repo(
      MockClient((_) async {
        if (calls++ == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        return http.Response(page([item]), 200);
      }),
      timeout: const Duration(milliseconds: 10),
    );
    expect((await r.getActivities()).length, 1);
    expect(calls, 2);
  });
  test('503 retries once and fails without cache', () async {
    var calls = 0;
    final r = repo(
      MockClient((_) async {
        calls++;
        return http.Response('', 503);
      }),
    );
    await expectLater(r.getActivities(), throwsA(isA<Exception>()));
    expect(calls, 2);
  });
  test('offline uses persistent cache for the same query', () async {
    final online = repo(
      MockClient((_) async => http.Response(page([item]), 200)),
    );
    await online.getActivities();
    final offline = repo(
      MockClient((_) async => throw http.ClientException('offline')),
    );
    expect((await offline.getActivities()).single.id, 'place:one');
    expect(offline.offline, isTrue);
    await expectLater(
      offline.search(const ActivityQuery(text: 'other')),
      throwsA(isA<Exception>()),
    );
  });

  group('fetch time', () {
    final fetched = DateTime.utc(2026, 12, 17, 9, 30);
    final failing = MockClient((_) async => throw http.ClientException('x'));
    ApiActivityRepository stamped() => ApiActivityRepository(
      baseUrl: 'https://example.test',
      client: MockClient((_) async => http.Response(page([item]), 200)),
      now: () => fetched,
    );

    test('a fresh answer has no cached time', () async {
      final r = repo(MockClient((_) async => http.Response(page([item]), 200)));
      await r.getActivities();
      expect(r.offline, isFalse);
      expect(r.cachedAt, isNull);
    });

    test('cached fallback reports offline and the saved time', () async {
      await stamped().getActivities();
      final r = repo(failing);
      expect((await r.getActivities()).single.id, 'place:one');
      expect(r.offline, isTrue);
      expect(r.cachedAt, fetched);
    });

    test('a fresh answer clears the time', () async {
      await stamped().getActivities();
      var down = true;
      final r = repo(
        MockClient(
          (_) async => down
              ? throw http.ClientException('x')
              : http.Response(page([item]), 200),
        ),
      );
      await r.getActivities();
      expect(r.cachedAt, fetched);
      down = false;
      await r.getActivities();
      expect(r.offline, isFalse);
      expect(r.cachedAt, isNull);
    });

    test('an old entry with no time still loads, time unknown', () async {
      late String key;
      final seed = repo(
        MockClient((request) async {
          key = 'activity.api.${request.url}';
          return http.Response(page([item]), 200);
        }),
      );
      await seed.getActivities();
      await SharedPreferencesAsync().setString(key, page([item]));
      final r = repo(failing);
      expect((await r.getActivities()).single.id, 'place:one');
      expect(r.offline, isTrue);
      expect(r.cachedAt, isNull);
    });

    test('an invalid answer does not replace a good entry', () async {
      await stamped().getActivities();
      final bad = repo(
        MockClient((_) async => http.Response('{"nope": 1}', 200)),
      );
      // The bad answer is rejected, so the saved copy answers instead.
      expect((await bad.getActivities()).single.id, 'place:one');
      expect(bad.offline, isTrue);
      expect(bad.cachedAt, fetched);
      final r = repo(failing);
      expect((await r.getActivities()).single.id, 'place:one');
      expect(r.cachedAt, fetched);
    });
  });
}
