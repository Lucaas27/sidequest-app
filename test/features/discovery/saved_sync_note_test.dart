import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/discovery/presentation/saved_spots_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_service.dart';

void main() {
  late SavedController saved;
  late FakeAuthService auth;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    saved = SavedController();
    await saved.load();
    final spots = await const SampleActivityRepository().getActivities();
    saved.toggle(spots.first);
    auth = FakeAuthService(savedSessionEmail: 'a@b.test');
  });

  Future<void> pump(WidgetTester tester, {required bool syncs}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SavedSpotsScreen(saved: saved, authService: auth, syncs: syncs),
        ),
      ),
    );
    await tester.pump();
  }

  final note = find.byKey(const Key('savedSyncWaiting'));

  testWidgets('signed in with waiting changes shows one quiet line', (
    tester,
  ) async {
    await auth.restoreSession();
    await pump(tester, syncs: true);
    expect(note, findsOneWidget);
    expect(
      find.text('Changes will sync when you are back online.'),
      findsOneWidget,
    );
  });

  testWidgets('no line when signed out', (tester) async {
    await pump(tester, syncs: true);
    expect(note, findsNothing);
  });

  testWidgets('no line when this build does not sync', (tester) async {
    await auth.restoreSession();
    await pump(tester, syncs: false);
    expect(note, findsNothing);
  });

  testWidgets('no line once everything is sent', (tester) async {
    await auth.restoreSession();
    await pump(tester, syncs: true);
    for (final c in saved.pendingChanges) {
      saved.markSynced(c.id, c.changedAt);
    }
    await tester.pump();
    expect(note, findsNothing);
  });
}
