import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/market/launch_cities.dart';
import 'package:sidequest/features/location/location_service.dart';
import 'package:sidequest/features/location/presentation/location_explanation.dart';
import 'package:sidequest/features/profile/application/onboarding_controller.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

class _Location implements LocationService {
  var calls = 0;
  @override
  Future<LocationResult> locate() async {
    calls++;
    return LocationResult(
      LocationAccess.granted,
      point: launchCities['Manchester'],
    );
  }
}

/// The feed behind the dialog keeps a spinner running, so pumpAndSettle
/// would never finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<_Location> _launch(WidgetTester tester, {bool rationale = false}) async {
  final service = _Location();
  await tester.pumpWidget(
    MaterialApp(
      home: AppShell(
        locationService: service,
        showLocationRationale: rationale,
      ),
    ),
  );
  await _settle(tester);
  return service;
}

void main() {
  // A person who saw the welcome but was never asked about location.
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'onboarding.seen': true});
  });

  testWidgets('first launch explains location in every build', (tester) async {
    final service = await _launch(tester);
    expect(find.text(locationExplanationTitle), findsOneWidget);
    expect(find.text(locationExplanationBody), findsOneWidget);
    expect(find.text(locationExplanationCityLine), findsOneWidget);
    expect(find.text('Use my location'), findsOneWidget);
    expect(find.text('Choose a city'), findsOneWidget);
    // Nothing was asked of the phone yet.
    expect(service.calls, 0);
  });

  testWidgets('the two buttons have the same size and style', (tester) async {
    await _launch(tester);
    final use = tester.getSize(
      find.widgetWithText(FilledButton, 'Use my location'),
    );
    final city = tester.getSize(
      find.widgetWithText(FilledButton, 'Choose a city'),
    );
    expect(use, city);
  });

  testWidgets('Use my location asks the phone and is remembered', (
    tester,
  ) async {
    final service = await _launch(tester);
    await tester.tap(find.text('Use my location'));
    await _settle(tester);
    expect(service.calls, 1);
    expect(find.text('Choose your city'), findsNothing);
    expect(
      await SharedPreferencesAsync().getBool(
        OnboardingController.locationExplainedKey,
      ),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    await _launch(tester);
    expect(find.text(locationExplanationTitle), findsNothing);
  });

  testWidgets('Choose a city opens the picker without asking the phone', (
    tester,
  ) async {
    final service = await _launch(tester);
    await tester.tap(find.text('Choose a city'));
    await _settle(tester);
    expect(find.text('Choose your city'), findsOneWidget);
    expect(find.textContaining('centred on the city you pick'), findsOneWidget);
    for (final city in launchCities.keys) {
      expect(find.text(city), findsOneWidget);
    }
    await tester.tap(find.text('Manchester'));
    await _settle(tester);
    expect(service.calls, 0);
    expect(
      await SharedPreferencesAsync().getBool(
        PreferencesController.locationServicesKey,
      ),
      isFalse,
    );
  });

  testWidgets('turning Location services on in Profile uses the same words', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'onboarding.seen': true,
          'onboarding.locationExplained': true,
          'profile.locationServices': false,
          'location.selectedCity': 'London',
        });
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _launch(tester, rationale: true);
    await tester.tap(
      find.descendant(
        of: find.byType(InkResponse),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Location services'));
    await _settle(tester);
    expect(find.text(locationExplanationBody), findsOneWidget);
    expect(find.text('Use my location'), findsOneWidget);
    expect(find.text('Choose a city'), findsOneWidget);
  });
}
