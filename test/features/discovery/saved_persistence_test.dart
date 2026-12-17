import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/activity_snapshot.dart';
import 'package:sidequest/features/activities/data/api_activity_repository.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/discovery/presentation/activity_detail_screen.dart';

import '../activities/bare_activity.dart';

base class _ThrowingPlatform extends InMemorySharedPreferencesAsync {
  _ThrowingPlatform() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw Exception('read failed');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw Exception('write failed');
}

/// Says the answer came from the phone's copy, and that the copy is empty.
class _OfflineNullRepo extends ApiActivityRepository {
  _OfflineNullRepo() : super(baseUrl: 'https://example.test') {
    offline = true;
  }

  @override
  Future<Activity?> getActivity(String id) async => null;
}

class _Repo implements ActivityRepository {
  _Repo(this.result, {this.throws = false, this.unsupported = false});

  final Activity? result;
  bool throws;
  final bool unsupported;

  Completer<void>? hold;

  @override
  Future<Activity?> getActivity(String id) async {
    await hold?.future;
    if (unsupported) throw const ActivityLookupUnsupported();
    if (throws) throw Exception('offline');
    return result;
  }

  @override
  Future<List<Activity>> getActivities() async => [?result];

  @override
  Future<List<Activity>> search(ActivityQuery query) async => [?result];
}

void main() {
  late List<Activity> activities;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    activities = await const SampleActivityRepository().getActivities();
  });

  Future<SavedController> restart() async {
    final c = SavedController();
    await c.load();
    return c;
  }

  test('saved spots survive a restart, in order', () async {
    final first = SavedController()
      ..toggle(activities[2])
      ..toggle(activities[0]);
    await pumpEventQueue();
    first.dispose();

    final second = await restart();
    expect(second.saved.map((a) => a.id), [activities[2].id, activities[0].id]);
    expect(second.saved.first.title, activities[2].title);
    expect(second.isSaved(activities[0].id), isTrue);
    second.dispose();
  });

  test('a removed spot stays removed after a restart', () async {
    final first = SavedController()
      ..toggle(activities[0])
      ..toggle(activities[1]);
    first.remove(activities[0].id);
    await pumpEventQueue();
    first.dispose();

    final second = await restart();
    expect(second.saved.map((a) => a.id), [activities[1].id]);
    second.dispose();
  });

  test('snapshots keep every field, including nulls', () async {
    final full = activities.first;
    for (final a in [...activities, bareActivity]) {
      final back = activityFromJson(activityToJson(a));
      expect(activityToJson(back), activityToJson(a));
    }
    final first = SavedController()..toggle(bareActivity);
    await pumpEventQueue();
    final second = await restart();
    expect(second.saved.single.timeSlots, isEmpty);
    expect(second.saved.single.price.isUnknown, isTrue);
    expect(second.saved.single.duration, isNull);
    expect(full.id, isNotEmpty);
    first.dispose();
    second.dispose();
  });

  test('corrupt stored data is ignored', () async {
    final storage = SharedPreferencesAsync();
    for (final bad in ['not json', '{"a":1}', '[1,2]', '']) {
      await storage.setString(SavedController.storageKey, bad);
      final c = await restart();
      expect(c.saved, isEmpty, reason: bad);
      c.dispose();
    }
  });

  test('a bad entry is skipped and the good ones load', () async {
    final storage = SharedPreferencesAsync();
    final good = activityToJson(activities[0]);
    final badEntry = {...good, 'id': 'x'}..remove('title');
    await storage.setString(
      SavedController.storageKey,
      '[${_json(badEntry)},${_json(good)}]',
    );
    final c = await restart();
    expect(c.saved.map((a) => a.id), [activities[0].id]);
    c.dispose();
  });

  test('corrupt data does not wipe spots saved this session', () async {
    await SharedPreferencesAsync().setString(SavedController.storageKey, '%%');
    final c = SavedController()..toggle(activities[0]);
    await c.load();
    expect(c.saved.map((a) => a.id), [activities[0].id]);
    c.dispose();
  });

  test('storage errors keep the session state', () async {
    SharedPreferencesAsyncPlatform.instance = _ThrowingPlatform();
    final c = SavedController();
    await c.load();
    expect(c.saved, isEmpty);
    c.toggle(activities[0]);
    await pumpEventQueue();
    expect(c.isSaved(activities[0].id), isTrue);
    c.dispose();
  });

  test('refresh replaces the snapshot of a saved spot only', () async {
    final c = SavedController()..toggle(bareActivity);
    c.refresh(
      Activity(
        id: bareActivity.id,
        title: 'Renamed',
        category: 'Outdoors',
        neighbourhood: 'Old Town',
        latitude: 1,
        longitude: 1,
        distanceKm: 1,
        rating: 4,
        hostName: 'h',
        hostUrl: 'https://example.com',
        description: 'd',
      ),
    );
    await pumpEventQueue();
    expect(c.saved.single.title, 'Renamed');
    c.refresh(activities[0]);
    expect(c.saved, hasLength(1));
    final again = await restart();
    expect(again.saved.single.title, 'Renamed');
    c.dispose();
    again.dispose();
  });

  group('detail screen with a repository', () {
    Future<void> pump(
      WidgetTester tester,
      ActivityRepository repo,
      SavedController saved, {
      bool settle = true,
    }) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityDetailScreen(
                    activity: bareActivity,
                    saved: saved,
                    repository: repo,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    testWidgets('an activity that is gone shows No longer listed', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      await pump(tester, _Repo(null), saved);
      expect(find.text('No longer listed'), findsOneWidget);
      expect(find.text(bareActivity.title), findsOneWidget);
      await tester.tap(find.text('Remove from saved').last);
      await tester.pumpAndSettle();
      expect(saved.isSaved(bareActivity.id), isFalse);
      expect(find.byType(ActivityDetailScreen), findsNothing);
      saved.dispose();
    });

    testWidgets('a listed activity refreshes the saved snapshot', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      final fresh = Activity(
        id: bareActivity.id,
        title: 'Fresh title',
        category: 'Outdoors',
        neighbourhood: 'Old Town',
        latitude: 1,
        longitude: 1,
        distanceKm: 1,
        rating: 4,
        hostName: 'h',
        hostUrl: 'https://example.com',
        description: 'd',
      );
      await pump(tester, _Repo(fresh), saved);
      expect(find.text('No longer listed'), findsNothing);
      expect(find.text('Fresh title'), findsOneWidget);
      expect(saved.saved.single.title, 'Fresh title');
      saved.dispose();
    });

    testWidgets('a lookup error keeps the details and the booking button', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      await pump(tester, _Repo(null, throws: true), saved);
      expect(find.text('No longer listed'), findsNothing);
      expect(find.text(bareActivity.title), findsOneWidget);
      expect(find.textContaining("Couldn't check"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Visit host site'), findsOneWidget);
      saved.dispose();
    });

    testWidgets('Try again recovers once the lookup works', (tester) async {
      final saved = SavedController()..toggle(bareActivity);
      final repo = _Repo(bareActivity, throws: true);
      await pump(tester, repo, saved);
      expect(find.text('Try again'), findsOneWidget);
      repo.throws = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsNothing);
      expect(find.textContaining("Couldn't check"), findsNothing);
      saved.dispose();
    });

    testWidgets('network down: a saved spot opens with a saved-earlier note', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      final repo = ApiActivityRepository(
        baseUrl: 'https://example.test',
        client: MockClient((_) async => throw http.ClientException('down')),
        storage: SharedPreferencesAsync(),
      );
      await pump(tester, repo, saved);
      expect(find.text(bareActivity.title), findsOneWidget);
      expect(find.text('No longer listed'), findsNothing);
      expect(find.byType(MaterialBanner), findsNothing);
      expect(find.textContaining('Saved earlier'), findsOneWidget);
      expect(find.textContaining('may be out of date'), findsOneWidget);
      expect(saved.isSaved(bareActivity.id), isTrue);
      saved.dispose();
    });

    testWidgets('a copy kept on the phone is never read as a removal', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      final repo = _OfflineNullRepo();
      await pump(tester, repo, saved);
      expect(find.text('No longer listed'), findsNothing);
      expect(find.text(bareActivity.title), findsOneWidget);
      expect(find.textContaining('Saved earlier'), findsOneWidget);
      saved.dispose();
    });

    testWidgets('offline with a stored copy says when it was fetched', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      var down = false;
      final id = bareActivity.id;
      final body = jsonEncode({
        'id': id,
        'title': bareActivity.title,
        'kind': 'experience',
        'source': 'viator',
        'price': {'kind': 'free'},
      });
      final repo = ApiActivityRepository(
        baseUrl: 'https://example.test',
        client: MockClient(
          (_) async =>
              down ? throw http.ClientException('x') : http.Response(body, 200),
        ),
        storage: SharedPreferencesAsync(),
        now: () => DateTime.utc(2026, 12, 17, 9, 30),
      );
      await repo.getActivity(id);
      down = true;
      await pump(tester, repo, saved);
      expect(find.text('No longer listed'), findsNothing);
      expect(find.textContaining('Saved earlier, on'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      saved.dispose();
    });

    testWidgets('a lookup the provider cannot answer shows no warning', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      await pump(tester, _Repo(null, unsupported: true), saved);
      expect(find.text('No longer listed'), findsNothing);
      expect(find.textContaining("Couldn't check"), findsNothing);
      expect(find.text('Visit host site'), findsOneWidget);
      saved.dispose();
    });

    testWidgets('an unverifiable event shows a short note and keeps booking', (
      tester,
    ) async {
      final saved = SavedController();
      await pump(tester, _Repo(null, unsupported: true), saved);
      expect(find.byKey(const Key('statusNote')), findsOneWidget);
      expect(find.text('Visit host site'), findsOneWidget);
      saved.dispose();
    });

    testWidgets('a failed lookup shows an inline note, not a banner', (
      tester,
    ) async {
      final saved = SavedController();
      await pump(tester, _Repo(null, throws: true), saved);
      expect(find.byType(MaterialBanner), findsNothing);
      expect(find.byKey(const Key('statusNote')), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Visit host site'), findsOneWidget);
      saved.dispose();
    });

    testWidgets('a confirmed removal hides the booking button', (tester) async {
      final saved = SavedController()..toggle(bareActivity);
      await pump(tester, _Repo(null), saved);
      expect(find.text('No longer listed'), findsOneWidget);
      expect(find.text('Visit host site'), findsNothing);
      saved.dispose();
    });

    testWidgets('details show while the lookup is still running', (
      tester,
    ) async {
      final saved = SavedController()..toggle(bareActivity);
      final repo = _Repo(bareActivity)..hold = Completer<void>();
      await pump(tester, repo, saved, settle: false);
      expect(find.byKey(const Key('detailLoading')), findsOneWidget);
      expect(find.text(bareActivity.title), findsOneWidget);
      repo.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('detailLoading')), findsNothing);
      saved.dispose();
    });
  });
}

String _json(Map<String, Object?> m) => jsonEncode(m);
