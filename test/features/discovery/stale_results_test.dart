import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/api_activity_repository.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

Map<String, Object?> _item(String id, String title) => {
  'id': id,
  'kind': 'place',
  'source': 'geoapify',
  'title': title,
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

String _page() => jsonEncode({
  'items': [_item('place:one', 'Riverside Park')],
  'sources': {},
  'cursor': null,
  'attribution': [],
});

const _note = 'They may be out of date.';

void main() {
  late bool down;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'onboarding.seen': true,
          'onboarding.locationExplained': true,
        });
    down = false;
  });

  ApiActivityRepository repo(DateTime Function()? now) => ApiActivityRepository(
    baseUrl: 'https://example.test',
    client: MockClient((_) async {
      if (down) throw http.ClientException('offline');
      return http.Response(_page(), 200);
    }),
    now: now,
  );

  Future<void> pump(WidgetTester tester, ApiActivityRepository r) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(repository: r),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Opens the feed once online so the saved copy exists, then reopens it.
  Future<void> reopenOffline(
    WidgetTester tester, {
    DateTime Function()? now,
  }) async {
    await pump(tester, repo(now));
    await tester.pumpWidget(const SizedBox());
    down = true;
    await pump(tester, repo(null));
  }

  testWidgets('old results stay with a note that has the time', (tester) async {
    final fetched = DateTime.now().subtract(const Duration(hours: 1));
    await reopenOffline(tester, now: () => fetched);

    expect(find.text('Riverside Park'), findsOneWidget);
    expect(find.byKey(const Key('staleNote')), findsOneWidget);
    final time = MaterialLocalizations.of(
      tester.element(find.byKey(const Key('staleNote'))),
    ).formatTimeOfDay(TimeOfDay.fromDateTime(fetched.toLocal()));
    expect(find.textContaining('Showing results from'), findsOneWidget);
    expect(find.textContaining(time), findsOneWidget);
    expect(find.textContaining(_note), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Nothing loaded yet'), findsNothing);
    expect(find.byType(MaterialBanner), findsNothing);
  });

  testWidgets('Try again clears the note when the network is back', (
    tester,
  ) async {
    await reopenOffline(tester);
    expect(find.byKey(const Key('staleNote')), findsOneWidget);

    down = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('staleNote')), findsNothing);
    expect(find.text('Riverside Park'), findsOneWidget);
  });

  testWidgets('Try again that fails keeps the list and the note', (
    tester,
  ) async {
    await reopenOffline(tester);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('staleNote')), findsOneWidget);
    expect(find.text('Riverside Park'), findsOneWidget);
    expect(find.text('Nothing loaded yet'), findsNothing);
  });

  testWidgets('a refresh that fails after a good load keeps the list', (
    tester,
  ) async {
    final r = repo(null);
    await pump(tester, r);
    expect(find.byKey(const Key('staleNote')), findsNothing);

    // Nothing saved for this query and no network: the old list must stay.
    down = true;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(find.text('Riverside Park'), findsOneWidget);
    expect(find.text('Nothing loaded yet'), findsNothing);
  });

  testWidgets('no saved copy still shows Nothing loaded yet', (tester) async {
    down = true;
    await pump(tester, repo(null));

    expect(find.text('Nothing loaded yet'), findsOneWidget);
    expect(find.byKey(const Key('staleNote')), findsNothing);
  });
}
