import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/api/me_client.dart';
import 'package:sidequest/core/auth/auth_service.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/location/location_controller.dart';
import 'package:sidequest/features/location/location_service.dart';
import 'package:sidequest/features/profile/application/delete_my_data.dart';
import 'package:sidequest/features/profile/application/onboarding_controller.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';
import 'package:sidequest/features/profile/application/preferences_sync.dart';
import 'package:sidequest/features/profile/application/recently_viewed_controller.dart';
import 'package:sidequest/features/profile/application/vibe_defaults_controller.dart';
import 'package:sidequest/features/profile/presentation/delete_data_section.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

import '../../support/fake_auth_service.dart';

class _FakeMe extends MeClient {
  _FakeMe(FakeAuthService auth, this.result)
    : super(auth: auth, baseUrl: 'https://api.example.test');

  DeleteResult result;
  int calls = 0;

  @override
  Future<DeleteResult> deleteAccount() async {
    calls++;
    return result;
  }
}

const _keys = [
  SavedController.storageKey,
  SavedController.changesKey,
  RecentlyViewedController.storageKey,
  VibeDefaultsController.storageKey,
  VibeDefaultsController.changedAtKey,
  PreferencesController.locationServicesKey,
  PreferencesController.changedAtKey,
  LocationController.cityKey,
  PreferencesSync.pendingKey,
  OnboardingController.seenKey,
  OnboardingController.locationExplainedKey,
];

Future<void> _seed() async {
  final repo = const SampleActivityRepository();
  final activities = await repo.getActivities();
  final saved = SavedController()..toggle(activities.first);
  await saved.load();
  await RecentlyViewedController().load();
  RecentlyViewedController().record(activities.last);
  await VibeDefaultsController().save(
    const FilterState(moods: {'Chill'}, maxPrice: 40),
  );
  await PreferencesController().setLocationServices(false);
  await LocationController(service: const PreviewLocationService())
      .selectCity('London');
  await SharedPreferencesAsync().setBool(PreferencesSync.pendingKey, true);
  await OnboardingController().markSeen();
  await OnboardingController().markLocationExplained();
  await Future<void>.delayed(const Duration(milliseconds: 50));
}

Future<Map<String, bool>> _stored() async {
  final s = SharedPreferencesAsync();
  final keys = await s.getKeys();
  return {for (final k in _keys) k: keys.contains(k)};
}

Future<void> _pump(
  WidgetTester tester,
  FakeAuthService auth,
  MeClient? me,
) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: AppShell(authService: auth, meClient: me),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
}

Future<void> _delete(WidgetTester tester) async {
  final button = find.byKey(const Key('deleteMyData'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('confirmDeleteMyData')));
  await tester.pumpAndSettle();
}

void main() {
  late FakeAuthService auth;
  deleteWaitTests();

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await _seed();
    auth = FakeAuthService(savedSessionEmail: 'a@b.test');
    await auth.restoreSession();
  });

  testWidgets('shows the action and asks first; cancel removes nothing', (
    tester,
  ) async {
    final me = _FakeMe(auth, DeleteResult.deleted);
    await _pump(tester, auth, me);
    await _delete(tester);
    expect(find.text('Delete my data?'), findsOneWidget);
    expect(find.textContaining('your account'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(me.calls, 0);
    expect(auth.state, isA<SignedIn>());
    expect((await _stored())[SavedController.storageKey], isTrue);
  });

  testWidgets('signed in and deleted: clears the phone and signs out', (
    tester,
  ) async {
    final me = _FakeMe(auth, DeleteResult.deleted);
    await _pump(tester, auth, me);
    await _delete(tester);
    await _confirm(tester);
    expect(me.calls, 1);
    expect(auth.state, isA<SignedOut>());
    expect(
      find.text('Your account and data are deleted. You are signed out.'),
      findsOneWidget,
    );
    // Every stored value is gone, including the pending sync flag.
    expect((await _stored()).values, everyElement(isFalse));
    expect(
      find.text('0 viewed · 0 saved', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.textContaining('No defaults yet'), findsOneWidget);
  });

  for (final (result, text) in [
    (DeleteResult.unavailable, 'not available yet'),
    (DeleteResult.offline, 'needs a connection'),
    (DeleteResult.failed, 'Something went wrong'),
    (DeleteResult.signedOut, 'You were signed out'),
  ]) {
    testWidgets('$result: nothing is removed and a message says so', (
      tester,
    ) async {
      final me = _FakeMe(auth, result);
      await _pump(tester, auth, me);
      await _delete(tester);
      await _confirm(tester);
      expect(me.calls, 1);
      expect(find.textContaining(text), findsOneWidget);
      expect(auth.state, isA<SignedIn>());
      // Pending changes stay put and are never cleared for another account.
      expect((await _stored()).values, everyElement(isTrue));
      expect(
        find.text('1 viewed · 1 saved', skipOffstage: false),
        findsOneWidget,
      );
    });
  }

  testWidgets('signed in with no server client: nothing is removed', (
    tester,
  ) async {
    await _pump(tester, auth, null);
    await _delete(tester);
    await _confirm(tester);
    expect(find.textContaining('not available yet'), findsOneWidget);
    expect((await _stored()).values, everyElement(isTrue));
  });

  testWidgets('signed out: clears the phone only, without asking the server', (
    tester,
  ) async {
    final out = FakeAuthService();
    final me = _FakeMe(out, DeleteResult.deleted);
    await _pump(tester, out, me);
    await _delete(tester);
    expect(find.textContaining('everything Sidequest keeps'), findsOneWidget);
    await _confirm(tester);
    expect(me.calls, 0);
    expect(find.text('Your data on this phone is deleted.'), findsOneWidget);
    expect((await _stored()).values, everyElement(isFalse));
  });
}

void deleteWaitTests() {
  testWidgets('while deleting the row says so and cannot be tapped again', (
    tester,
  ) async {
    final gate = Completer<DeleteDataOutcome>();
    var calls = 0;
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DeleteDataSection(
            authService: FakeAuthService(),
            onDelete: ({required bool signedIn}) {
              calls++;
              return gate.future;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('deleteMyData')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmDeleteMyData')));
    await tester.pumpAndSettle();
    expect(find.text('Deleting…'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deleteMyData')));
    await tester.pump();
    expect(calls, 1);
    gate.complete(DeleteDataOutcome.deviceCleared);
    await tester.pumpAndSettle();
    expect(find.text('Delete my data'), findsOneWidget);
  });
}
