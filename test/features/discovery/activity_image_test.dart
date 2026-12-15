import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/presentation/activity_format.dart';
import 'package:sidequest/features/discovery/presentation/activity_image.dart';

import '../activities/bare_activity.dart';

Activity _with({String? url, String? asset}) => Activity(
  id: 'i',
  title: 'T',
  category: 'C',
  neighbourhood: 'N',
  latitude: 0,
  longitude: 0,
  distanceKm: 1,
  rating: 4,
  hostName: 'H',
  hostUrl: 'https://example.com',
  description: 'd',
  imageUrl: url,
  imageAsset: asset,
);

Future<void> _pump(WidgetTester tester, Activity a) => tester.pumpWidget(
  MaterialApp(
    home: SizedBox(width: 200, height: 120, child: ActivityImage(activity: a)),
  ),
);

void main() {
  testWidgets('shows the network image when imageUrl is set', (tester) async {
    await _pump(
      tester,
      _with(
        url: 'https://img.example.com/a.jpg',
        asset: 'assets/images/pottery-wheel.jpg',
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<ResizeImage>());
  });

  testWidgets('lets the browser show a photo whose host sends no CORS header', (
    tester,
  ) async {
    await _pump(tester, _with(url: 'https://img.example.com/a.jpg'));
    final resize =
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    final network = resize.imageProvider as NetworkImage;
    expect(network.webHtmlElementStrategy, WebHtmlElementStrategy.fallback);
  });

  testWidgets('a photo that fails to load becomes the placeholder', (
    tester,
  ) async {
    // The test binding answers every request with an error.
    await _pump(
      tester,
      _with(
        url: 'https://img.example.com/broken.jpg',
        asset: 'assets/images/pottery-wheel.jpg',
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(LucideIcons.image), findsOneWidget);
    // The bundled photo is not shown for a failed remote one.
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage),
      findsNothing,
    );
    tester.takeException();
  });

  for (final url in ['', '   ', 'not a url', 'ftp://img.example.com/a.jpg']) {
    testWidgets('treats "$url" as no photo', (tester) async {
      await _pump(tester, _with(url: url));
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(LucideIcons.image), findsOneWidget);
    });
  }

  testWidgets('shows the asset when there is no imageUrl', (tester) async {
    await _pump(tester, _with(asset: 'assets/images/pottery-wheel.jpg'));
    expect(tester.widget<Image>(find.byType(Image)).image, isA<AssetImage>());
  });

  testWidgets('shows a placeholder block with neither', (tester) async {
    await _pump(tester, bareActivity);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(Icon), findsOneWidget);
  });

  test('price formatting', () {
    String? line(ActivityPrice p) => formatPriceLine(_withPrice(p));
    expect(line(const ActivityPrice(from: 42)), r'£42 / person');
    expect(
      line(const ActivityPrice(from: 12.5, currency: 'GBP')),
      '£12.50 / person',
    );
    expect(line(const ActivityPrice(from: 20, to: 60)), r'£20-£60 / person');
    expect(line(const ActivityPrice.free()), 'Free');
    expect(line(const ActivityPrice.unknown()), isNull);
  });
}

Activity _withPrice(ActivityPrice p) => Activity(
  id: 'p',
  title: 'T',
  category: 'C',
  neighbourhood: 'N',
  latitude: 0,
  longitude: 0,
  distanceKm: 1,
  rating: 4,
  hostName: 'H',
  hostUrl: 'https://example.com',
  description: 'd',
  price: p,
);
