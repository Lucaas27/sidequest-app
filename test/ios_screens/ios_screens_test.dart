// Simulator-free stand-in for the iOS screenshot and flow checks (#116).
//
// Renders the real app in the widget-test engine at the logical size and safe
// area insets of three iPhones, drives the flows the native test covers, checks
// that content clears the notch, Dynamic Island and home indicator, and writes
// a PNG of each screen to SCREENSHOT_DIR (default build/ios_screens, which is
// gitignored). No committed baselines: pictures are evidence, not goldens.
//
// What this does NOT show: iOS Safari/UIKit rendering, touch feel, the real
// permission prompt or device fonts. The integration_test run on a macOS
// simulator (scripts/ios_sim_tests.sh, CI job `ios-simulator`) covers those.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/location/location_service.dart';
import 'package:sidequest/main.dart';

class Device {
  const Device(this.name, this.width, this.height, this.top, this.bottom);
  final String name;
  final double width;
  final double height;

  /// Safe-area insets in logical pixels (status bar / Dynamic Island, home
  /// indicator).
  final double top;
  final double bottom;
}

const devices = [
  Device('iphone-se', 375, 667, 20, 0),
  Device('iphone-16', 393, 852, 59, 34),
  Device('iphone-16-pro-max', 440, 956, 62, 34),
];

class _Location implements LocationService {
  const _Location(this.result);
  final LocationResult result;
  @override
  Future<LocationResult> locate() async => result;
}

const _granted = _Location(
  LocationResult(
    LocationAccess.granted,
    point: GeoPoint(latitude: 51.5074, longitude: -0.1278),
  ),
);
const _denied = _Location(LocationResult(LocationAccess.denied));

final _outDir = Directory(
  Platform.environment['SCREENSHOT_DIR'] ?? 'build/ios_screens',
);

/// Loads the Lucide icon font from the resolved package, so screenshots show
/// icons and not placeholder boxes.
Future<void> _loadIcons() async {
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final pkg = (config['packages'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'lucide_icons_flutter');
  final rootUri = Uri.parse('${pkg['rootUri']}/');
  final root = rootUri.isAbsolute
      ? rootUri
      : Directory('.dart_tool').absolute.uri.resolveUri(rootUri);
  final fonts = {
    'packages/lucide_icons_flutter/Lucide': 'assets/lucide.ttf',
    for (final w in [100, 200, 300, 400, 500, 600])
      'packages/lucide_icons_flutter/Lucide$w':
          'assets/build_font/LucideVariable-w$w.ttf',
  };
  for (final e in fonts.entries) {
    final loader = FontLoader(e.key)
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File.fromUri(root.resolve(e.value)).readAsBytesSync(),
          ),
        ),
      );
    await loader.load();
  }
}

Future<void> _loadFonts() async {
  await _loadIcons();
  const families = {
    'DMSans': ['assets/fonts/DMSans[opsz,wght].ttf'],
    'HankenGrotesk': ['assets/fonts/HankenGrotesk[wght].ttf'],
    'DMMono': [
      'assets/fonts/DMMono-Regular.ttf',
      'assets/fonts/DMMono-Medium.ttf',
    ],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final path in e.value) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
      );
    }
    await loader.load();
  }
}

void _setDevice(WidgetTester tester, Device d) {
  const dpr = 3.0;
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = Size(d.width * dpr, d.height * dpr);
  final inset = FakeViewPadding(top: d.top * dpr, bottom: d.bottom * dpr);
  tester.view.padding = inset;
  tester.view.viewPadding = inset;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetPadding();
    tester.view.resetViewPadding();
  });
}

const _frameKey = Key('screenshotFrame');

Widget _app(LocationService location) => RepaintBoundary(
  key: _frameKey,
  child: SidequestApp(locationService: location),
);

Future<void> _launch(
  WidgetTester tester,
  Device d, {
  LocationService location = _granted,
}) async {
  _setDevice(tester, d);
  await tester.pumpWidget(_app(location));
  await tester.pumpAndSettle();
}

Future<void> _shot(WidgetTester tester, Device d, String screen) async {
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_frameKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${_outDir.path}/${d.name}/$screen.png')
      ..createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(InkResponse), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// The tab bar must end above the home indicator and no text may sit under
/// the status bar / Dynamic Island.
void _expectSafeArea(WidgetTester tester, Device d) {
  final screen = Size(d.width, d.height);
  final tabBottom = tester.getRect(find.text('Explore').last).bottom;
  expect(
    tabBottom,
    lessThanOrEqualTo(screen.height - d.bottom),
    reason: 'tab labels sit under the home indicator on ${d.name}',
  );
  final top = tester.getRect(find.byType(Scaffold).first).top;
  expect(top, greaterThanOrEqualTo(0));
  for (final t in tester.widgetList<Text>(find.byType(Text))) {
    final r = tester.getRect(find.byWidget(t).first);
    if (r.isEmpty) continue;
    expect(
      r.top,
      greaterThanOrEqualTo(d.top - 0.5),
      reason: '"${t.data}" under the status bar on ${d.name}',
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  for (final d in devices) {
    group(d.name, () {
      testWidgets('launch to Discover and every tab', (tester) async {
        await _launch(tester, d);
        expect(find.text('Explore'), findsWidgets);
        expect(find.byKey(const Key('locationPickerButton')), findsOneWidget);
        _expectSafeArea(tester, d);
        await _shot(tester, d, '01-discover');
        for (final (label, shot) in [
          ('Mood Quiz', '02-quiz'),
          ('Saved', '03-saved-empty'),
          ('Profile', '04-profile'),
          ('Explore', '05-explore-again'),
        ]) {
          await _tab(tester, label);
          _expectSafeArea(tester, d);
          await _shot(tester, d, shot);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('detail and filters sheet', (tester) async {
        await _launch(tester, d);
        await tester.tap(find.byKey(const Key('filtersButton')));
        await tester.pumpAndSettle();
        expect(find.text('Price range'), findsOneWidget);
        await _shot(tester, d, '06-filters');
        await tester.tap(find.byKey(const Key('sheet-close')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('card-pottery-wheel')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('card-pottery-wheel')));
        await tester.pumpAndSettle();
        await _shot(tester, d, '07-detail');
        expect(tester.takeException(), isNull);
      });

      testWidgets('saved spot survives a restart', (tester) async {
        await _launch(tester, d);
        await tester.ensureVisible(
          find.bySemanticsLabel('Save Wheel-throwing pottery class'),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsLabel('Save Wheel-throwing pottery class'),
        );
        await tester.pumpAndSettle();
        // Restart: a fresh widget tree over the same (in-memory) storage.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(_app(_granted));
        await tester.pumpAndSettle();
        await _tab(tester, 'Saved');
        expect(
          find.byKey(const Key('saved-card-pottery-wheel')),
          findsOneWidget,
        );
        await _shot(tester, d, '08-saved-after-restart');
      }, semanticsEnabled: true);

      testWidgets('denied location shows the city picker', (tester) async {
        await _launch(tester, d, location: _denied);
        expect(find.text('Choose your city'), findsOneWidget);
        await _shot(tester, d, '09-city-picker-denied');
      });

      testWidgets('granted location shows no city picker', (tester) async {
        await _launch(tester, d);
        expect(find.text('Choose your city'), findsNothing);
      });
    });
  }
}
