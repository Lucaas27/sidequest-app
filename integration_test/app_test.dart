// Native iOS Simulator checks for #116, run by scripts/ios_sim_tests.sh (and the
// `ios-simulator` CI job). Uses sample data and no keys. The real location
// plugin runs: the script sets the simulator's permission and position with
// `xcrun simctl privacy` and `xcrun simctl location` before each run, and
// passes LOCATION_CASE (granted | denied) and SHOT_PREFIX (the device name).
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sidequest/features/location/location_service.dart';
import 'package:sidequest/main.dart';

const _locationCase = String.fromEnvironment(
  'LOCATION_CASE',
  defaultValue: 'granted',
);
const _prefix = String.fromEnvironment('SHOT_PREFIX', defaultValue: 'sim');

/// Like pumpAndSettle, but fails after 20 s (not 10 min) if something keeps
/// animating, such as a spinner that never finishes.
Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 20),
);

Widget _app() => SidequestApp(locationService: GeolocatorLocationService());

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(InkResponse), matching: find.text(label)),
  );
  await _settle(tester);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> shot(WidgetTester tester, String name) async {
    await _settle(tester);
    await binding.takeScreenshot('$_prefix-$_locationCase-$name');
  }

  /// The tab bar must end above the home indicator.
  void expectSafeArea(WidgetTester tester) {
    final view = tester.view;
    final inset = view.padding.bottom / view.devicePixelRatio;
    final height = view.physicalSize.height / view.devicePixelRatio;
    final bottom = tester.getRect(find.text('Explore').last).bottom;
    expect(bottom, lessThanOrEqualTo(height - inset));
  }

  if (_locationCase == 'denied') {
    testWidgets('denied location permission shows the city picker', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      await _settle(tester);
      expect(find.text('Choose your city'), findsOneWidget);
      await shot(tester, 'city-picker');
      await tester.tap(find.text('Manchester'));
      await _settle(tester);
      expect(find.text('Choose your city'), findsNothing);
      expect(find.textContaining('Manchester'), findsWidgets);
    });
    return;
  }

  testWidgets('launch, tabs, filters, quiz, detail, save and restart', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await _settle(tester);

    // Launch lands on Discover; granted location means no city picker.
    expect(find.text('Choose your city'), findsNothing);
    expect(find.byKey(const Key('locationPickerButton')), findsOneWidget);
    expectSafeArea(tester);
    await shot(tester, 'discover');

    // Filters sheet.
    await tester.tap(find.byKey(const Key('filtersButton')));
    await _settle(tester);
    expect(find.text('Price range'), findsOneWidget);
    await shot(tester, 'filters');
    await tester.tap(find.byKey(const Key('sheet-close')));
    await _settle(tester);

    // Quiz tab, then Profile, then back to Explore.
    await _tab(tester, 'Mood Quiz');
    expectSafeArea(tester);
    await shot(tester, 'quiz');
    await _tab(tester, 'Profile');
    await shot(tester, 'profile');
    await _tab(tester, 'Explore');

    // Detail, then back.
    const card = Key('card-pottery-wheel');
    await tester.ensureVisible(find.byKey(card));
    await _settle(tester);
    await tester.tap(find.byKey(card));
    await _settle(tester);
    expect(find.text('Wheel-throwing pottery class'), findsWidgets);
    await shot(tester, 'detail');
    await tester.pageBack();
    await _settle(tester);

    // Save it, restart the app tree over the same on-device storage, and see it
    // on Saved.
    await tester.tap(
      find.bySemanticsLabel('Save Wheel-throwing pottery class'),
    );
    await _settle(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app());
    await _settle(tester);
    await _tab(tester, 'Saved');
    expect(find.byKey(const Key('saved-card-pottery-wheel')), findsOneWidget);
    await shot(tester, 'saved');
  });
}
