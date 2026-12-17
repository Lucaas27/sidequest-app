import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/market/launch_cities.dart';
import 'package:sidequest/core/market/market.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/location/location_service.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

import '../activities/experience_samples.dart';

class _Refused implements LocationService {
  _Refused(this.access);
  final LocationAccess access;
  @override
  Future<LocationResult> locate() async => LocationResult(access);
}

class _Recording implements ActivityRepository {
  final points = <GeoPoint?>[];
  static const _sample = ExperienceSampleRepository();

  @override
  Future<List<Activity>> getActivities() => _sample.getActivities();

  @override
  Future<List<Activity>> search(ActivityQuery query) {
    points.add(query.location);
    return _sample.search(query);
  }

  @override
  Future<Activity?> getActivity(String id) async => null;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'onboarding.seen': true,
          'onboarding.locationExplained': true,
        });
  });

  for (final access in [
    LocationAccess.denied,
    LocationAccess.permanentlyDenied,
    LocationAccess.serviceOff,
  ]) {
    testWidgets('$access: feed shows the city and Change reloads it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _Recording();
      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(repository: repo, locationService: _Refused(access)),
        ),
      );
      await _settle(tester);

      // The picker shows once; closing it keeps the default city.
      expect(find.text('Choose your city'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await _settle(tester);
      expect(find.text('Choose your city'), findsNothing);

      expect(find.byKey(const Key('feedLoading')), findsNothing);
      expect(find.byKey(const Key('feedError')), findsNothing);
      expect(find.text('Wheel-throwing pottery class'), findsOneWidget);
      expect(find.text('In ${launchMarket.city}'), findsOneWidget);
      expect(find.byKey(const Key('locationNote')), findsOneWidget);
      expect(
        find.textContaining("phone's Settings"),
        access == LocationAccess.permanentlyDenied
            ? findsOneWidget
            : findsNothing,
      );
      expect(find.textContaining('Near you'), findsNothing);
      expect(repo.points.last, launchCities[launchMarket.city]);

      final other = launchCities.keys.firstWhere((c) => c != launchMarket.city);
      await tester.tap(find.byKey(const Key('locationNoteButton')));
      await _settle(tester);
      await tester.tap(find.text(other).last);
      await _settle(tester);

      expect(find.text('In $other'), findsOneWidget);
      expect(repo.points.last, launchCities[other]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a chosen city is not asked for again', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'onboarding.seen': true,
          'onboarding.locationExplained': true,
          'location.selectedCity': launchCities.keys.last,
        });
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          repository: _Recording(),
          locationService: _Refused(LocationAccess.denied),
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('Choose your city'), findsNothing);
    expect(find.text('In ${launchCities.keys.last}'), findsOneWidget);
  });
}
