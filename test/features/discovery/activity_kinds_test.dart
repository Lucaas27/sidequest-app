import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/presentation/activity_card.dart';
import 'package:sidequest/features/discovery/presentation/activity_detail_screen.dart';

import '../activities/bare_activity.dart';

// Saturday 14 December 2024, 8:00 PM in the test's local time zone.
final _saturday = DateTime(2024, 12, 14, 20);
// Wednesday 11 December 2024, 3:00 PM.
final _wednesdayNoon = DateTime(2024, 12, 11, 15);

Activity _event({
  DateTime? startsAt,
  DateTime? endsAt,
  String? venue = 'Fort Mason Center',
  String category = 'Music',
}) => Activity(
  id: 'e',
  title: 'Rooftop jazz night',
  category: category,
  neighbourhood: 'Marina',
  kind: ActivityKind.event,
  startsAt: startsAt,
  endsAt: endsAt,
  venue: venue,
  latitude: 37.8,
  longitude: -122.4,
  distanceMiles: 3.4,
  rating: 4.5,
  hostName: 'Bay Jazz Society',
  hostUrl: 'https://example.com/jazz',
  description: 'Live music.',
);

OpeningHours _hours() => OpeningHours([
  for (var d = 1; d <= 7; d++)
    OpeningPeriod(weekday: d, opensAtMinutes: 8 * 60, closesAtMinutes: 22 * 60),
]);

Activity _place({OpeningHours? hours, String category = 'Food and drink'}) =>
    Activity(
      id: 'p',
      title: 'Corner Bean café',
      category: category,
      neighbourhood: 'Noe Valley',
      kind: ActivityKind.place,
      openingHours: hours,
      latitude: 37.75,
      longitude: -122.43,
      distanceMiles: 2.7,
      rating: 4.4,
      hostName: 'Corner Bean',
      hostUrl: 'https://example.com/bean',
      description: 'A café.',
    );

Activity _experience({
  Duration? duration = const Duration(hours: 2),
  int? groupSize = 8,
  List<TimeSlot> slots = const [],
}) => Activity(
  id: 'x',
  title: 'Pottery class',
  category: 'Craft',
  neighbourhood: 'Mission',
  latitude: 37.7,
  longitude: -122.4,
  distanceMiles: 1.2,
  duration: duration,
  groupSize: groupSize,
  rating: 4.8,
  hostName: 'Clay',
  hostUrl: 'https://example.com/clay',
  timeSlots: slots,
  description: 'Clay.',
);

Future<void> pumpCard(
  WidgetTester tester,
  Activity a, {
  DateTime? now,
  bool use24Hour = false,
}) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24Hour),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ActivityCard(
            activity: a,
            favourite: false,
            onTap: () {},
            onToggleFavourite: () {},
            now: now,
          ),
        ),
      ),
    ),
  );
}

Future<void> pumpDetail(WidgetTester tester, Activity a) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: ActivityDetailScreen(activity: a),
    ),
  );
}

void main() {
  group('opening hours', () {
    test('open, closed, and past midnight', () {
      final hours = OpeningHours(const [
        OpeningPeriod(weekday: 5, opensAtMinutes: 600, closesAtMinutes: 1560),
      ]);
      // Friday 2024-12-13.
      expect(hours.statusAt(DateTime(2024, 12, 13, 12)).isOpen, isTrue);
      expect(hours.statusAt(DateTime(2024, 12, 13, 9)).isOpen, isFalse);
      // Saturday 01:00 is still Friday's period (closes 02:00).
      final late = hours.statusAt(DateTime(2024, 12, 14, 1));
      expect(late.isOpen, isTrue);
      expect(late.closesAtMinutes, 120);
      expect(hours.statusAt(DateTime(2024, 12, 14, 3)).isOpen, isFalse);
    });
  });

  group('card', () {
    testWidgets('experience shows duration and group size when known', (
      tester,
    ) async {
      await pumpCard(tester, _experience());
      expect(find.text('1.2 mi · Mission · 2 hours · Up to 8'), findsOneWidget);
      expect(find.text('Craft'), findsOneWidget);
    });

    testWidgets('experience hides duration and group size when unknown', (
      tester,
    ) async {
      await pumpCard(tester, _experience(duration: null, groupSize: null));
      expect(find.text('1.2 mi · Mission'), findsOneWidget);
    });

    testWidgets('event shows date, time and venue', (tester) async {
      await pumpCard(tester, _event(startsAt: _saturday));
      expect(
        find.text('Sat, Dec 14 · 8:00 PM · Fort Mason Center'),
        findsOneWidget,
      );
    });

    testWidgets('event time follows the 24-hour device setting', (
      tester,
    ) async {
      await pumpCard(tester, _event(startsAt: _saturday), use24Hour: true);
      expect(
        find.text('Sat, Dec 14 · 20:00 · Fort Mason Center'),
        findsOneWidget,
      );
    });

    testWidgets('event shows the device-zone time of a UTC instant', (
      tester,
    ) async {
      final utc = _saturday.toUtc();
      await pumpCard(tester, _event(startsAt: utc));
      expect(find.textContaining('8:00 PM'), findsOneWidget);
    });

    testWidgets('event with no date shows only the venue', (tester) async {
      await pumpCard(tester, _event());
      expect(find.text('Fort Mason Center'), findsOneWidget);
    });

    testWidgets('event with no date and no venue falls back to the area', (
      tester,
    ) async {
      await pumpCard(tester, _event(venue: null));
      expect(find.text('Marina'), findsOneWidget);
    });

    testWidgets('place open shows when it closes', (tester) async {
      await pumpCard(tester, _place(hours: _hours()), now: _wednesdayNoon);
      expect(
        find.text('Open until 10:00 PM · 2.7 mi · Noe Valley'),
        findsOneWidget,
      );
    });

    testWidgets('place outside its hours shows Closed now', (tester) async {
      await pumpCard(
        tester,
        _place(hours: _hours()),
        now: DateTime(2024, 12, 11, 23),
      );
      expect(find.text('Closed now · 2.7 mi · Noe Valley'), findsOneWidget);
    });

    testWidgets('place with no hours shows no status', (tester) async {
      await pumpCard(tester, _place(), now: _wednesdayNoon);
      expect(find.text('2.7 mi · Noe Valley'), findsOneWidget);
      expect(find.textContaining('Open'), findsNothing);
      expect(find.textContaining('Closed'), findsNothing);
    });

    testWidgets('tag shows the kind when the category is missing', (
      tester,
    ) async {
      await pumpCard(tester, _event(category: ''));
      expect(find.text('Event'), findsOneWidget);
      await pumpCard(tester, _place(category: ' '));
      expect(find.text('Place'), findsOneWidget);
    });
  });

  group('detail', () {
    testWidgets('event shows date, time range and venue in the facts', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        _event(startsAt: _saturday, endsAt: DateTime(2024, 12, 14, 23)),
      );
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Sat, Dec 14'), findsOneWidget);
      expect(find.text('8:00 PM - 11:00 PM'), findsOneWidget);
      expect(find.text('Venue'), findsOneWidget);
      expect(find.text('Fort Mason Center'), findsOneWidget);
      expect(find.text('Pick a time'), findsNothing);
    });

    testWidgets('event with start only shows the start time', (tester) async {
      await pumpDetail(tester, _event(startsAt: _saturday));
      expect(find.text('8:00 PM'), findsOneWidget);
    });

    testWidgets('event with no date and no venue has no facts card', (
      tester,
    ) async {
      await pumpDetail(tester, _event(venue: null));
      expect(find.text('Date'), findsNothing);
      expect(find.text('Time'), findsNothing);
      expect(find.text('Venue'), findsNothing);
    });

    testWidgets('place shows status and the weekly hours', (tester) async {
      await pumpDetail(tester, _place(hours: _hours()));
      expect(find.text('Hours'), findsOneWidget);
      expect(find.text('Opening hours'), findsOneWidget);
      expect(find.text('8:00 AM - 10:00 PM'), findsNWidgets(7));
    });

    testWidgets('place with no hours shows no hours', (tester) async {
      await pumpDetail(tester, _place());
      expect(find.text('Hours'), findsNothing);
      expect(find.text('Opening hours'), findsNothing);
    });

    testWidgets('place closed on a day lists it as Closed', (tester) async {
      await pumpDetail(
        tester,
        _place(
          hours: OpeningHours(const [
            OpeningPeriod(
              weekday: 1,
              opensAtMinutes: 480,
              closesAtMinutes: 1320,
            ),
          ]),
        ),
      );
      expect(find.text('Closed'), findsNWidgets(6));
    });

    testWidgets('experience slots are chosen by date', (tester) async {
      await pumpDetail(
        tester,
        _experience(
          slots: [
            TimeSlot(
              timeLabel: '10:00 AM',
              spotsLeft: 3,
              startsAt: DateTime(2024, 12, 14, 10),
            ),
            TimeSlot(
              timeLabel: '2:00 PM',
              startsAt: DateTime(2024, 12, 14, 14),
            ),
            TimeSlot(
              timeLabel: '11:00 AM',
              startsAt: DateTime(2024, 12, 15, 11),
            ),
          ],
        ),
      );
      expect(find.text('Sat, Dec 14'), findsOneWidget);
      expect(find.text('Sun, Dec 15'), findsOneWidget);
      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('2:00 PM'), findsOneWidget);
      expect(find.text('11:00 AM'), findsNothing);
      // Spots left show only where known.
      expect(find.text('3 spots left'), findsOneWidget);
      expect(find.textContaining('spots left'), findsOneWidget);

      await tester.tap(find.text('Sun, Dec 15'));
      await tester.pump();
      expect(find.text('11:00 AM'), findsOneWidget);
      expect(find.text('10:00 AM'), findsNothing);
    });

    testWidgets('slots with no date show no date selector', (tester) async {
      await pumpDetail(
        tester,
        _experience(slots: const [TimeSlot(timeLabel: '10:00 AM')]),
      );
      expect(find.text('10:00 AM'), findsWidgets);
      expect(find.textContaining('Dec'), findsNothing);
    });

    testWidgets('experience with nothing known renders', (tester) async {
      await pumpDetail(tester, bareActivity);
      expect(find.text('Bare minimum walk'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
