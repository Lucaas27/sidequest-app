import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/auth/auth_service.dart';
import 'package:sidequest/core/theme/app_theme.dart';

import '../../support/fake_auth_service.dart';

import 'package:sidequest/features/shell/presentation/app_shell.dart';

const pottery = 'Wheel-throwing pottery class';
const potteryId = 'pottery-wheel';
const bar = 'Vinyl listening bar night';

Future<void> pumpShell(
  WidgetTester tester, {
  double width = 390,
  AuthService? auth,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: auth == null ? const AppShell() : AppShell(authService: auth),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(InkResponse), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
}

void main() {
  late SemanticsHandle semantics;
  setUp(() {
    // Saved spots persist, so each test starts on empty storage.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'onboarding.seen': true,
          'onboarding.locationExplained': true,
        });
    semantics = TestWidgetsFlutterBinding.ensureInitialized().ensureSemantics();
  });
  tearDown(() => semantics.dispose());

  testWidgets('empty state shows with nothing saved', (tester) async {
    await pumpShell(tester);
    await openTab(tester, 'Saved');

    expect(find.text('No saved spots yet'), findsOneWidget);
    expect(find.text('0 saved'), findsOneWidget);
    expect(
      find.textContaining('Tap the heart on any activity'),
      findsOneWidget,
    );
    expect(find.text('Saved placeholder'), findsNothing);
    expect(find.byKey(const Key('saved-card-$potteryId')), findsNothing);
  });

  testWidgets('empty Saved offers a button that opens Explore', (tester) async {
    await pumpShell(tester);
    await openTab(tester, 'Saved');
    await tester.tap(find.byKey(const Key('savedFindActivities')));
    await tester.pumpAndSettle();
    expect(find.text('No saved spots yet'), findsNothing);
    expect(find.text(pottery), findsWidgets);
  });

  testWidgets('empty Saved offers Sign in when signed out with accounts', (
    tester,
  ) async {
    await pumpShell(tester, auth: FakeAuthService());
    await openTab(tester, 'Saved');
    expect(find.byKey(const Key('savedSignIn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('savedSignIn')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('empty Saved has no Sign in without accounts', (tester) async {
    await pumpShell(tester, auth: FakeAuthService(isAvailable: false));
    await openTab(tester, 'Saved');
    expect(find.byKey(const Key('savedSignIn')), findsNothing);
    expect(find.byKey(const Key('savedFindActivities')), findsOneWidget);
  });

  testWidgets('empty Saved has no Sign in when signed in', (tester) async {
    await pumpShell(
      tester,
      auth: FakeAuthService(savedSessionEmail: 'a@example.com'),
    );
    await openTab(tester, 'Saved');
    expect(find.byKey(const Key('savedSignIn')), findsNothing);
    expect(find.byKey(const Key('savedFindActivities')), findsOneWidget);
  });

  testWidgets('saving from Discovery lists it on Saved', (tester) async {
    await pumpShell(tester);
    await tapLabel(tester, 'Save $pottery');
    await openTab(tester, 'Saved');

    expect(
      find.descendant(
        of: find.byKey(const Key('saved-card-$potteryId')),
        matching: find.text(pottery),
      ),
      findsOneWidget,
    );
    expect(find.text('1 saved'), findsOneWidget);
    expect(find.text('No saved spots yet'), findsNothing);
  });

  testWidgets('saving from Detail lists it on Saved', (tester) async {
    await pumpShell(tester);
    await tester.tap(find.byKey(const Key('card-$potteryId')));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Save activity');
    expect(find.bySemanticsLabel('Remove from saved'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Saved');

    expect(find.byKey(const Key('saved-card-$potteryId')), findsOneWidget);
    expect(find.text('1 saved'), findsOneWidget);
  });

  testWidgets('removing on Saved un-hearts Explore and shows empty state', (
    tester,
  ) async {
    await pumpShell(tester);
    await tapLabel(tester, 'Save $pottery');
    await tapLabel(tester, 'Save $bar');
    await openTab(tester, 'Saved');
    expect(find.text('2 saved'), findsOneWidget);

    await tapLabel(tester, 'Remove $pottery from saved');
    expect(find.byKey(const Key('saved-card-$potteryId')), findsNothing);
    expect(find.text('1 saved'), findsOneWidget);

    await tapLabel(tester, 'Remove $bar from saved');
    expect(find.text('No saved spots yet'), findsOneWidget);
    expect(find.text('0 saved'), findsOneWidget);

    await openTab(tester, 'Explore');
    expect(find.bySemanticsLabel('Save $pottery'), findsOneWidget);
    expect(find.bySemanticsLabel('Save $bar'), findsOneWidget);
  });

  testWidgets('Detail opened from Saved removes the spot', (tester) async {
    await pumpShell(tester);
    await tapLabel(tester, 'Save $pottery');
    await openTab(tester, 'Saved');

    await tester.tap(find.byKey(const Key('saved-card-$potteryId')));
    await tester.pumpAndSettle();
    expect(find.text(pottery), findsWidgets);
    expect(find.bySemanticsLabel('Remove from saved'), findsOneWidget);

    await tapLabel(tester, 'Remove from saved');
    expect(find.bySemanticsLabel('Save activity'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('saved-card-$potteryId')), findsNothing);
    expect(find.text('No saved spots yet'), findsOneWidget);
  });
}
