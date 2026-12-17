import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/core/market/launch_cities.dart';
import 'package:sidequest/features/location/location_controller.dart';
import 'package:sidequest/features/location/location_service.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/profile/application/preferences_controller.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

class _FakeLocation implements LocationService {
  _FakeLocation(this.result);
  final LocationResult result;
  var calls = 0;

  @override
  Future<LocationResult> locate() async {
    calls++;
    return result;
  }
}

class _RecordingRepository implements ActivityRepository {
  final queries = <ActivityQuery>[];
  @override
  Future<List<Activity>> getActivities() async => [];
  @override
  Future<List<Activity>> search(ActivityQuery query) async {
    queries.add(query);
    return [];
  }

  @override
  Future<Activity?> getActivity(String id) async => null;
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'onboarding.seen': true,
          'onboarding.locationExplained': true,
        });
  });

  for (final access in LocationAccess.values) {
    test('handles $access from the injected location service', () async {
      final point = access == LocationAccess.granted
          ? launchCities['Manchester']
          : null;
      final fake = _FakeLocation(LocationResult(access, point: point));
      final controller = LocationController(service: fake);

      await controller.load(enabled: true);

      expect(fake.calls, 1);
      expect(controller.access, access);
      if (access == LocationAccess.granted) {
        expect(controller.point, point);
      } else {
        expect(controller.needsCityPicker, isTrue);
        expect(controller.point, launchCities['London']);
      }
    });
  }

  test(
    'disabled location does not call the service and saves city choice',
    () async {
      final fake = _FakeLocation(const LocationResult(LocationAccess.granted));
      final controller = LocationController(service: fake);

      await controller.load(enabled: false);
      await controller.selectCity('Edinburgh');

      expect(fake.calls, 0);
      expect(controller.point, launchCities['Edinburgh']);
      expect(
        await SharedPreferencesAsync().getString(LocationController.cityKey),
        'Edinburgh',
      );
    },
  );

  testWidgets('first feed search uses the device point when granted', (
    tester,
  ) async {
    final point = launchCities['Manchester']!;
    final service = _FakeLocation(
      LocationResult(LocationAccess.granted, point: point),
    );
    final repository = _RecordingRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(repository: repository, locationService: service),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.queries, isNotEmpty);
    expect(repository.queries.first.location, point);
  });

  testWidgets('turning location off makes no permission request', (
    tester,
  ) async {
    final service = _FakeLocation(const LocationResult(LocationAccess.granted));
    final repository = _RecordingRepository();
    final preferences = PreferencesController()..setLocationServices(false);
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          repository: repository,
          preferences: preferences,
          locationService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(service.calls, 0);
    expect(repository.queries.first.location, launchCities['London']);
  });

  testWidgets('denied location opens city picker and applies selected city', (
    tester,
  ) async {
    final service = _FakeLocation(const LocationResult(LocationAccess.denied));
    final repository = _RecordingRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(repository: repository, locationService: service),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose your city'), findsOneWidget);
    await tester.tap(find.text('Manchester'));
    await tester.pumpAndSettle();
    expect(find.text('Manchester · Under £50 · Any mood'), findsOneWidget);
    expect(repository.queries.last.location, launchCities['Manchester']);
  });

  testWidgets('choosing the city already shown does not search again', (
    tester,
  ) async {
    final service = _FakeLocation(const LocationResult(LocationAccess.denied));
    final repository = _RecordingRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(repository: repository, locationService: service),
      ),
    );
    await tester.pumpAndSettle();
    final before = repository.queries.length;
    await tester.tap(find.text('London'));
    await tester.pumpAndSettle();
    expect(repository.queries.length, before);
  });
}
