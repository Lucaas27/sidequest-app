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

Widget _app() => SidequestApp(locationService: GeolocatorLocationService());

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(InkResponse), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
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
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('Choose your city'), findsOneWidget);
      await shot(tester, 'city-picker');
      await tester.tap(find.text('Manchester'));
      await tester.pumpAndSettle();
      expect(find.text('Choose your city'), findsNothing);
      expect(find.textContaining('Manchester'), findsWidgets);
    });
    return;
  }

  testWidgets('launch, tabs, filters, quiz, detail, save and restart', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Launch lands on Discover; granted location means no city picker.
    expect(find.text('Choose your city'), findsNothing);
    expect(find.byKey(const Key('locationPickerButton')), findsOneWidget);
    expectSafeArea(tester);
    await shot(tester, 'discover');

    // Filters sheet.
    await tester.tap(find.byKey(const Key('filtersButton')));
    await tester.pumpAndSettle();
    expect(find.text('Price range'), findsOneWidget);
    await shot(tester, 'filters');
    await tester.tap(find.byKey(const Key('sheet-close')));
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(card));
    await tester.pumpAndSettle();
    expect(find.text('Wheel-throwing pottery class'), findsWidgets);
    await shot(tester, 'detail');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Save it, restart the app tree over the same on-device storage, and see it
    // on Saved.
    await tester.tap(
      find.bySemanticsLabel('Save Wheel-throwing pottery class'),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await _tab(tester, 'Saved');
    expect(find.byKey(const Key('saved-card-pottery-wheel')), findsOneWidget);
    await shot(tester, 'saved');
  });
}
