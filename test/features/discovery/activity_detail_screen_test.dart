import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/discovery/presentation/activity_detail_screen.dart';
import 'package:sidequest/features/discovery/presentation/discovery_destinations.dart';
import 'package:sidequest/features/discovery/presentation/host_site_launcher.dart';

class _FakeLauncher implements HostSiteLauncher {
  _FakeLauncher({this.result = true, this.throws = false});

  final bool result;
  final bool throws;
  final List<Uri> opened = [];

  @override
  Future<bool> openExternal(Uri uri) async {
    opened.add(uri);
    if (throws) throw Exception('no browser');
    return result;
  }
}

Activity _activity({
  bool hostVerified = true,
  String? source,
  String? bookingUrl,
  String hostUrl = 'https://example.com/clay-and-kiln',
  String? imageCredit,
  String? imageUrl,
  ActivityKind kind = ActivityKind.experience,
  List<TimeSlot> timeSlots = const [
    TimeSlot(timeLabel: '10:00 AM', spotsLeft: 3),
    TimeSlot(timeLabel: '2:00 PM', spotsLeft: 5),
  ],
}) => Activity(
  id: 'a',
  source: source,
  kind: kind,
  title: 'Wheel-throwing pottery class',
  category: 'Craft',
  neighbourhood: 'Shoreditch',
  latitude: 37.77,
  longitude: -122.42,
  distanceKm: 1.2,
  duration: const Duration(minutes: 90),
  groupSize: 8,
  price: const ActivityPrice(from: 42),
  rating: 4.8,
  statusLine: 'Open',
  imageAsset: 'assets/images/missing.jpg',
  imageCredit: imageCredit,
  imageUrl: imageUrl,
  bookingUrl: bookingUrl,
  hostName: 'Clay & Kiln Studio',
  hostUrl: hostUrl,
  timeSlots: timeSlots,
  description: 'Learn to centre clay.',
  inclusions: const ['Clay and tools'],
  skillLevel: 'Beginner',
  hostVerified: hostVerified,
);

Future<void> pumpDetail(
  WidgetTester tester,
  Activity activity, {
  HostSiteLauncher? launcher,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: ActivityDetailScreen(
        activity: activity,
        launcher: launcher ?? _FakeLauncher(),
      ),
    ),
  );
}

bool _selected(WidgetTester tester, String label) =>
    tester
        .getSemantics(find.text(label).first)
        .getSemanticsData()
        .flagsCollection
        .isSelected ==
    Tristate.isTrue;

void main() {
  testWidgets('openActivityDetail shows the detail screen', (tester) async {
    final activity = _activity();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                openActivityDetail(context, activity, SavedController()),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(DestinationPlaceholder), findsNothing);
    expect(find.text(activity.title), findsOneWidget);
    expect(find.text('Craft'), findsOneWidget);
    expect(find.text('Learn to centre clay.'), findsOneWidget);
    expect(find.text('Hosted by Clay & Kiln Studio'), findsOneWidget);
    expect(find.text("What you'll do"), findsOneWidget);
    expect(find.text('90 min'), findsOneWidget);
    expect(find.text('8 max'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('slot selection moves and the bar stays pinned', (tester) async {
    await pumpDetail(tester, _activity());

    expect(_selected(tester, '10:00 AM'), isTrue);
    expect(_selected(tester, '2:00 PM'), isFalse);

    await tester.ensureVisible(find.text('2:00 PM'));
    await tester.tap(find.text('2:00 PM'));
    await tester.pump();
    expect(_selected(tester, '10:00 AM'), isFalse);
    expect(_selected(tester, '2:00 PM'), isTrue);

    final scrollable = find.byType(SingleChildScrollView);
    await tester.drag(scrollable, const Offset(0, -3000));
    await tester.pump();
    expect(find.text('Visit host site'), findsOneWidget);
    await tester.drag(scrollable, const Offset(0, 3000));
    await tester.pump();
    expect(find.text('Visit host site'), findsOneWidget);
  });

  testWidgets('Visit host site opens the host url once', (tester) async {
    final launcher = _FakeLauncher();
    await pumpDetail(tester, _activity(), launcher: launcher);

    await tester.tap(find.text('Visit host site'));
    await tester.pump();

    expect(launcher.opened, [Uri.parse('https://example.com/clay-and-kiln')]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('provider action opens bookingUrl through the launcher', (
    tester,
  ) async {
    final launcher = _FakeLauncher();
    await pumpDetail(
      tester,
      _activity(
        source: 'ticketmaster',
        bookingUrl: 'https://tickets.example/event',
      ),
      launcher: launcher,
    );
    await tester.tap(find.text('Get tickets'));
    await tester.pump();
    expect(launcher.opened, [Uri.parse('https://tickets.example/event')]);
  });

  for (final launcher in [
    _FakeLauncher(result: false),
    _FakeLauncher(throws: true),
  ]) {
    testWidgets('launch failure shows a message (throws: ${launcher.throws})', (
      tester,
    ) async {
      await pumpDetail(tester, _activity(), launcher: launcher);

      await tester.tap(find.text('Visit host site'));
      await tester.pump();

      expect(
        find.text("Opening the host's site needs a connection."),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('verified icon follows hostVerified', (tester) async {
    await pumpDetail(tester, _activity());
    expect(find.bySemanticsLabel('Verified host'), findsOneWidget);

    await pumpDetail(tester, _activity(hostVerified: false));
    expect(find.bySemanticsLabel('Verified host'), findsNothing);
  });

  testWidgets('missing booking link and description are hidden', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      const Activity(
        id: 'place',
        source: 'geoapify',
        title: 'Park',
        category: 'Outdoors',
        neighbourhood: '',
        latitude: 0,
        longitude: 0,
        distanceKm: 0,
        rating: null,
        hostName: 'Provider',
        hostUrl: '',
        description: '',
      ),
    );
    expect(find.text('Visit host site'), findsNothing);
    expect(find.text("What you'll do"), findsNothing);
    expect(find.text('★ null'), findsNothing);
    expect(find.text('1 / 5'), findsNothing);
    expect(find.bySemanticsLabel('Copy link'), findsNothing);
  });

  testWidgets('copies the title and booking link with feedback', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<dynamic, dynamic>)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpDetail(
      tester,
      _activity(bookingUrl: 'https://tickets.example/event'),
    );
    await tester.tap(find.bySemanticsLabel('Copy link'));
    await tester.pump();
    expect(
      copied,
      'Wheel-throwing pottery class\nhttps://tickets.example/event',
    );
    expect(find.text('Activity link copied'), findsOneWidget);
  });

  testWidgets('hides copy for invalid links', (tester) async {
    await pumpDetail(
      tester,
      _activity(bookingUrl: 'javascript:alert(1)', hostUrl: 'not a link'),
    );
    expect(find.bySemanticsLabel('Copy link'), findsNothing);
  });

  for (final (source, label, attribution) in [
    ('viator', 'Book on Viator', 'Listed on Viator'),
    ('ticketmaster', 'Get tickets', 'Event from Ticketmaster'),
    ('skiddle', 'Get tickets', 'Event from Skiddle'),
    ('geoapify', 'Visit website', 'Map data © OpenStreetMap contributors'),
  ]) {
    testWidgets(
      '$source shows its label and attribution, and hides CTA without URL',
      (tester) async {
        final withUrl = _activity(
          source: source,
          bookingUrl: 'https://provider.example/item',
          imageCredit: 'Provider photo credit',
          kind: source == 'geoapify'
              ? ActivityKind.place
              : (source == 'viator'
                    ? ActivityKind.experience
                    : ActivityKind.event),
        );
        await pumpDetail(tester, withUrl);
        expect(find.text(label), findsOneWidget);
        expect(find.text(attribution), findsOneWidget);
        expect(find.text('Photo: Provider photo credit'), findsOneWidget);

        await pumpDetail(tester, _activity(source: source));
        expect(find.text(attribution), findsOneWidget);
        expect(find.text('Visit host site'), findsNothing);
        expect(find.text('Book on Viator'), findsNothing);
        expect(find.text('Get tickets'), findsNothing);
        expect(find.text('Visit website'), findsNothing);
      },
    );
  }

  for (final source in ['viator', 'ticketmaster']) {
    testWidgets('$source shows affiliate disclosure', (tester) async {
      await pumpDetail(
        tester,
        _activity(source: source, bookingUrl: 'https://provider.example/item'),
      );
      expect(
        find.text('We may earn a commission when you book'),
        findsOneWidget,
      );
    });
  }

  testWidgets('places do not show affiliate disclosure', (tester) async {
    await pumpDetail(
      tester,
      _activity(source: 'geoapify', bookingUrl: 'https://place.example'),
    );
    expect(find.text('We may earn a commission when you book'), findsNothing);
  });

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('source and photo credit fit at $width px', (tester) async {
      await pumpDetail(
        tester,
        _activity(
          source: 'viator',
          bookingUrl: 'https://provider.example/item',
          imageCredit: 'Provider photo credit',
        ),
        width: width,
      );
      expect(find.text('Listed on Viator'), findsOneWidget);
      expect(find.text('Photo: Provider photo credit'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [375.0, 430.0]) {
    testWidgets(
      'provider photo frame is capped in width and height at $width',
      (tester) async {
        await pumpDetail(
          tester,
          _activity(
            source: 'skiddle',
            imageUrl: 'https://photos.example/small.jpg',
            imageCredit: 'Skiddle',
          ),
          width: width,
        );
        final size = tester.getSize(find.byType(Image).first);
        expect(size.width, lessThanOrEqualTo(300));
        expect(size.height, lessThanOrEqualTo(180));
        expect(find.text('Photo: Skiddle'), findsOneWidget);
      },
    );
  }

  for (final width in [320.0, 375.0, 430.0]) {
    testWidgets('booking bar uses the width at $width px', (tester) async {
      await pumpDetail(
        tester,
        _activity(source: 'skiddle', bookingUrl: 'https://skiddle.example/e'),
        width: width,
      );
      final button = tester.getRect(find.byType(FilledButton));
      final disclosure = tester.getRect(
        find.text('We may earn a commission when you book'),
      );
      expect(button.width, width - 40);
      expect(button.height, greaterThanOrEqualTo(48));
      expect(disclosure.top, greaterThanOrEqualTo(button.bottom));
      expect(button.bottom, lessThanOrEqualTo(800));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Get tickets opens the booking link', (tester) async {
    final launcher = _FakeLauncher();
    await pumpDetail(
      tester,
      _activity(source: 'skiddle', bookingUrl: 'https://skiddle.example/e'),
      launcher: launcher,
    );
    await tester.tap(find.text('Get tickets'));
    expect(launcher.opened.single.toString(), 'https://skiddle.example/e');
  });

  testWidgets('no slots omits Pick a time', (tester) async {
    await pumpDetail(tester, _activity(timeSlots: const []));
    expect(find.text('Pick a time'), findsNothing);
    expect(find.text('Clay & Kiln Studio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favourite toggles its label', (tester) async {
    await pumpDetail(tester, _activity());
    expect(find.bySemanticsLabel('Save activity'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Save activity'));
    await tester.pump();
    expect(find.bySemanticsLabel('Remove from saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('long and missing content', () {
    final longTitle =
        'An extraordinarily long titled evening of jazz, poetry '
        'and late night street food across three riverside venues';
    Activity eventAt(String venue) => Activity(
      id: 'e',
      kind: ActivityKind.event,
      title: longTitle,
      category: 'Music',
      neighbourhood: '',
      latitude: 51.5,
      longitude: -0.1,
      distanceKm: 0.6,
      rating: null,
      hostName: 'Skiddle',
      hostUrl: 'https://example.com/e',
      description: 'Test data',
      startsAt: DateTime.utc(2026, 12, 20, 19),
      endsAt: DateTime.utc(2026, 12, 20, 22),
      venue: venue,
    );
    final event = eventAt(
      'The Very Long Named Roundhouse Concert Hall and Arts Centre',
    );

    testWidgets('a long title uses the smaller heading', (tester) async {
      await pumpDetail(tester, event, width: 375);
      final style = tester.widget<Text>(find.byKey(const Key('detailTitle')));
      expect(
        style.style?.fontSize,
        AppTheme.light().textTheme.headlineLarge!.fontSize,
      );
      await pumpDetail(tester, _activity(), width: 375);
      final short = tester.widget<Text>(find.byKey(const Key('detailTitle')));
      expect(
        short.style?.fontSize,
        AppTheme.light().textTheme.displayMedium!.fontSize,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long venue sits on its own row, full width', (tester) async {
      await pumpDetail(tester, event, width: 375);
      final venue = tester.getSize(find.text(event.venue!));
      expect(venue.width, greaterThan(200));
      expect(venue.height, lessThan(70), reason: 'two lines at most');
      expect(find.text('Date'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a short venue stays beside the date and time', (tester) async {
      await pumpDetail(tester, eventAt('The Roundhouse'), width: 375);
      expect(
        tester.getTopLeft(find.text('The Roundhouse')).dy,
        tester.getTopLeft(find.text('7:00 PM - 10:00 PM').first).dy,
      );
    });

    testWidgets('without a photo the header is shorter', (tester) async {
      await pumpDetail(tester, event, width: 375);
      final hero = tester.getSize(find.byType(AspectRatio).first);
      expect(hero.height, closeTo(125, 1));
    });

    testWidgets('an empty address leaves no stray dot', (tester) async {
      await pumpDetail(tester, event, width: 375);
      expect(find.text('0.6 km away'), findsOneWidget);
    });
  });

  for (final width in [375.0, 430.0, 1200.0]) {
    testWidgets('no overflow at $width with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final activity =
          (await const SampleActivityRepository().getActivities()).first;
      await pumpDetail(tester, activity, width: width);
      expect(tester.takeException(), isNull);
    });
  }
}
