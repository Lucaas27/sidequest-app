import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/map/presentation/map_surface.dart';

import '../activities/bare_activity.dart';

Activity _priced(ActivityPrice price) => Activity(
  id: bareActivity.id,
  title: bareActivity.title,
  category: bareActivity.category,
  neighbourhood: bareActivity.neighbourhood,
  latitude: bareActivity.latitude,
  longitude: bareActivity.longitude,
  distanceKm: bareActivity.distanceKm,
  rating: bareActivity.rating,
  hostName: bareActivity.hostName,
  hostUrl: bareActivity.hostUrl,
  description: bareActivity.description,
  price: price,
);

void main() {
  group('pinLabel', () {
    test('shows Free for a free activity', () {
      expect(pinLabel(_priced(const ActivityPrice.free())), 'Free');
    });

    test('shows the lowest price', () {
      expect(pinLabel(_priced(const ActivityPrice(from: 42, to: 60))), '£42');
    });

    test('is null when the price is unknown', () {
      expect(pinLabel(_priced(const ActivityPrice.unknown())), isNull);
    });
  });

  group('MapCreditLine', () {
    testWidgets('shows the OpenFreeMap and OpenStreetMap credit', (
      tester,
    ) async {
      final opened = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 375,
                child: MapCreditLine(
                  onOpenLink: (uri) async => opened.add(uri),
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        find.text(
          'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(MapCreditLine.text),
        findsOneWidget,
        reason: 'screen readers hear the credit as a link',
      );
      // Fits the narrowest supported phone width without being cut off.
      final credit = find.byKey(const Key('mapCredit'));
      final drawnWidth =
          tester.getBottomRight(credit).dx - tester.getTopLeft(credit).dx;
      expect(drawnWidth, lessThanOrEqualTo(375));
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.text(MapCreditLine.text, findRichText: true),
            )
            .didExceedMaxLines,
        isFalse,
      );

      await tester.tap(find.byKey(const Key('mapCredit')));
      expect(opened, [Uri.parse('https://www.openstreetmap.org/copyright')]);
    });
  });

  group('defaultMapSurface', () {
    Widget build(BuildContext context) => defaultMapSurface(
      context,
      const [bareActivity],
      const [bareActivity],
      null,
      (_) {},
      ValueNotifier(const GeoPoint(latitude: 51.5, longitude: -0.12)),
      (_, _, _) {},
    );

    testWidgets('is the offline map in tests', (tester) async {
      late Widget surface;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            surface = build(context);
            return const SizedBox();
          },
        ),
      );
      expect(surface, isA<FallbackMapSurface>());
    });

    testWidgets('is the MapLibre street map in the app', (tester) async {
      useFallbackMapSurface = false;
      addTearDown(() => useFallbackMapSurface = true);
      late Widget surface;
      // Only the widget is created; it is never pumped, so no platform view
      // or network map is made.
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            surface = build(context);
            return const SizedBox();
          },
        ),
      );
      expect(surface, isA<MapLibreMapSurface>());
      expect(mapStyleUrl, 'https://tiles.openfreemap.org/styles/liberty');
      expect(MapLibreMapSurface.initialZoom, 11.5);
    });
  });
}
