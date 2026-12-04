import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/discovery/presentation/activity_detail_screen.dart';
import 'package:sidequest/features/discovery/presentation/activity_map_surface.dart';
import 'package:sidequest/features/discovery/presentation/map_explorer_screen.dart';
import 'package:sidequest/features/discovery/presentation/maps_config.dart';

const pottery = 'Wheel-throwing pottery class';
const bar = 'Vinyl listening bar night';
const pourOver = 'Pour-over coffee workshop';
const kayak = 'Sunrise lake kayak paddle';

Future<List<Activity>> _sample() =>
    const SampleActivityRepository().getActivities();

Future<void> pumpMap(
  WidgetTester tester, {
  List<Activity>? activities,
  double width = 390,
  double height = 844,
}) async {
  final list = activities ?? await _sample();
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MapExplorerScreen(
                    activities: list,
                    saved: SavedController(),
                    surfaceBuilder: FallbackMapSurface.new,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder pin(String id) => find.byKey(Key('pin-$id'));

Future<void> tapPill(WidgetTester tester, String label) async {
  final pill = find.byKey(Key('map-category-$label'));
  await tester.ensureVisible(pill);
  await tester.tap(pill);
  await tester.pumpAndSettle();
}

Color? pinFill(WidgetTester tester, String id) =>
    (tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: pin(id),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration)
        .color;

void main() {
  testWidgets('shows a pin per activity, four pills and the first card', (
    tester,
  ) async {
    await pumpMap(tester);

    expect(find.byType(MapPricePin), findsNWidgets(4));
    final icons = {
      'All spots': null,
      'Creative': LucideIcons.palette,
      'Outdoors': LucideIcons.kayak,
      'Cozy night': LucideIcons.album,
    };
    for (final entry in icons.entries) {
      final pill = find.byKey(Key('map-category-${entry.key}'));
      expect(pill, findsOneWidget);
      final icon = find.descendant(of: pill, matching: find.byType(Icon));
      if (entry.value == null) {
        expect(icon, findsNothing);
      } else {
        expect(tester.widget<Icon>(icon).icon, entry.value);
      }
    }
    expect(find.text('\$42'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(pottery),
      ),
      findsOneWidget,
    );
    expect(find.text('\$42 / person'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text('View spot'), findsOneWidget);
    expect(find.byKey(const Key('listButton')), findsOneWidget);
    final scheme = Theme.of(tester.element(find.byType(MapExplorerScreen)))
        .colorScheme;
    expect(pinFill(tester, 'pottery-wheel'), scheme.onSurface);
    expect(pinFill(tester, 'listening-bar'), scheme.surfaceContainerLowest);
  });

  testWidgets('tapping a pin selects it and updates the card', (tester) async {
    await pumpMap(tester);

    await tester.tap(pin('lake-kayak'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(kayak),
      ),
      findsOneWidget,
    );
    final scheme = Theme.of(tester.element(find.byType(MapExplorerScreen)))
        .colorScheme;
    expect(pinFill(tester, 'lake-kayak'), scheme.onSurface);
    expect(pinFill(tester, 'pottery-wheel'), scheme.surfaceContainerLowest);
  });

  testWidgets('category pills filter the pins and move the selection', (
    tester,
  ) async {
    await pumpMap(tester);

    await tapPill(tester, 'Outdoors');
    expect(find.byType(MapPricePin), findsOneWidget);
    expect(pin('lake-kayak'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(kayak),
      ),
      findsOneWidget,
    );

    await tapPill(tester, 'Creative');
    expect(find.byType(MapPricePin), findsNWidgets(2));
    expect(pin('pottery-wheel'), findsOneWidget);
    expect(pin('listening-bar'), findsOneWidget);

    await tapPill(tester, 'Cozy night');
    expect(find.byType(MapPricePin), findsNWidgets(2));
    expect(pin('listening-bar'), findsOneWidget);
    expect(pin('pour-over'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(bar),
      ),
      findsOneWidget,
    );

    await tapPill(tester, 'All spots');
    expect(find.byType(MapPricePin), findsNWidgets(4));
  });

  testWidgets('keeps the selection when it is still in the pill', (
    tester,
  ) async {
    await pumpMap(tester);

    await tester.tap(pin('listening-bar'));
    await tester.pumpAndSettle();
    await tapPill(tester, 'Creative');

    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(bar),
      ),
      findsOneWidget,
    );
  });

  testWidgets('location button and dot are display-only', (tester) async {
    await pumpMap(tester);

    expect(find.byKey(const Key('userDot')), findsOneWidget);
    await tester.tap(find.byKey(const Key('myLocationButton')));
    await tester.pumpAndSettle();

    expect(find.byType(MapExplorerScreen), findsOneWidget);
    expect(find.byType(MapPricePin), findsNWidgets(4));
    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(pottery),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping the card opens the selected activity', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpMap(tester);

    await tester.tap(pin('pour-over'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('spotCard')));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityDetailScreen), findsOneWidget);
    expect(find.text(pourOver), findsWidgets);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MapExplorerScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('spotCard')),
        matching: find.text(pourOver),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('List and Back return to the previous screen', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpMap(tester);
    await tester.tap(find.byKey(const Key('listButton')));
    await tester.pumpAndSettle();
    expect(find.byType(MapExplorerScreen), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MapExplorerScreen), findsNothing);
    semantics.dispose();
  });

  testWidgets('shows the empty state with no activities', (tester) async {
    await pumpMap(tester, activities: const []);

    expect(find.text('No spots to show here'), findsOneWidget);
    expect(find.byType(MapPricePin), findsNothing);
    expect(find.byKey(const Key('spotCard')), findsNothing);
    expect(find.byKey(const Key('map-category-Outdoors')), findsOneWidget);
  });

  testWidgets('shows the empty state when a pill matches nothing', (
    tester,
  ) async {
    final all = await _sample();
    await pumpMap(tester, activities: [all.first]);

    await tapPill(tester, 'Outdoors');
    expect(find.text('No spots to show here'), findsOneWidget);
    expect(find.byKey(const Key('spotCard')), findsNothing);

    await tapPill(tester, 'All spots');
    expect(find.byType(MapPricePin), findsOneWidget);
    expect(find.byKey(const Key('spotCard')), findsOneWidget);
  });

  testWidgets('controls have semantics labels and 44 px targets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpMap(tester);

    for (final label in [
      'Back',
      'List',
      'All spots',
      'Creative',
      'Outdoors',
      'Cozy night',
      'Center on my location',
      'View $pottery',
      '$pottery, \$42',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    for (final key in [
      const Key('listButton'),
      const Key('myLocationButton'),
      const Key('spotCard'),
      const Key('map-category-Creative'),
      const Key('pin-pottery-wheel'),
    ]) {
      expect(tester.getSize(find.byKey(key)).height, greaterThanOrEqualTo(44));
    }
    semantics.dispose();
  });

  for (final width in [375.0, 430.0, 1280.0]) {
    testWidgets('lays out without overflow at $width px', (tester) async {
      await pumpMap(tester, width: width);

      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byKey(const Key('spotCard')));
      final list = tester.getRect(find.byKey(const Key('listButton')));
      expect(list.bottom, lessThanOrEqualTo(card.top));
      for (final a in await _sample()) {
        final rect = tester.getRect(pin(a.id));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(width));
        expect(rect.bottom, lessThanOrEqualTo(card.top));
      }
    });
  }

  test('MapsConfig has no key under flutter test', () {
    expect(MapsConfig.hasKey, isFalse);
  });
}
