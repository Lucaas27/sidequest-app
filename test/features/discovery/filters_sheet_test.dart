import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';

import '../activities/experience_samples.dart';

import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';

Future<void> pumpFeed(
  WidgetTester tester, {
  FilterController? filters,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: DiscoveryFeed(
          repository: const ExperienceSampleRepository(),
          filters: filters,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Future<void> openSheet(WidgetTester tester) => tapKey(tester, 'filtersButton');

Future<void> setSlider(WidgetTester tester, String key, double v) async {
  tester.widget<Slider>(find.byKey(Key(key))).onChanged!(v);
  await tester.pumpAndSettle();
}

/// What a screen reader announces for a slider: the value on its child node.
String? speechOf(WidgetTester tester, String key) {
  String? speech;
  tester.getSemantics(find.byKey(Key(key))).visitChildren((node) {
    speech ??= node.value.isEmpty ? null : node.value;
    return true;
  });
  return speech;
}

Future<void> apply(WidgetTester tester) => tapKey(tester, 'sheet-apply');

const pottery = 'Wheel-throwing pottery class';
const bar = 'Vinyl listening bar night';

void main() {
  testWidgets('neighbourhood choices come from results and filter them', (
    tester,
  ) async {
    await pumpFeed(tester);
    await openSheet(tester);
    expect(find.byKey(const Key('sheet-Shoreditch')), findsOneWidget);
    expect(find.byKey(const Key('sheet-Hackney')), findsNothing);
    await tapKey(tester, 'sheet-Shoreditch');
    await apply(tester);
    expect(find.text(pottery), findsOneWidget);
    expect(find.text(bar), findsNothing);
  });

  testWidgets('button opens the sheet with its sections', (tester) async {
    await pumpFeed(tester);
    expect(find.text('Location'), findsNothing);
    await openSheet(tester);

    for (final t in [
      'Filters',
      'Location',
      'Price range',
      'Mood & vibe',
      'When',
      'Clear all',
      'Show spots',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('price slider reads Any price at the maximum', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    expect(find.text('Any price'), findsOneWidget);
    expect(find.text('Up to £120'), findsNothing);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('Any price')), findsWidgets);
    handle.dispose();
  });

  testWidgets('filter controls can be changed before applying', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await tapKey(tester, 'sheet-Creative');
    expect(find.text('Show spots'), findsOneWidget);
    await tapKey(tester, 'sheet-Creative');
    expect(find.text('Show spots'), findsOneWidget);
    await setSlider(tester, 'sheet-distance', 2);
    expect(find.text('Show spots'), findsOneWidget);
    await setSlider(tester, 'sheet-distance', 1);
    expect(find.text('Show spots'), findsOneWidget);
  });

  testWidgets('apply updates chips, count and cards', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await tapKey(tester, 'sheet-Creative');
    await setSlider(tester, 'sheet-price', 45);
    expect(find.text('Up to £45'), findsOneWidget);
    await apply(tester);

    expect(find.text('Filters'), findsNothing);
    expect(find.byKey(const Key('summary-Under £45')), findsOneWidget);
    expect(find.byKey(const Key('summary-Creative')), findsOneWidget);
    expect(find.text('2 spots'), findsOneWidget);
    expect(find.text(pottery), findsOneWidget);
    expect(find.text(bar), findsOneWidget);
    expect(find.text('Sunrise lake kayak paddle'), findsNothing);
    expect(find.text('London · Under £45 · Creative'), findsOneWidget);
  });

  testWidgets('default search text is unchanged', (tester) async {
    await pumpFeed(tester);
    expect(find.text('London · Under £50 · Any mood'), findsOneWidget);
  });

  testWidgets('close and swipe discard edits', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await tapKey(tester, 'sheet-Outdoors');
    await tapKey(tester, 'sheet-close');
    expect(find.text('Filters'), findsNothing);
    expect(find.text('4 spots'), findsOneWidget);
    expect(find.byKey(const Key('summary-Outdoors')), findsNothing);

    await openSheet(tester);
    expect(find.text('Show spots'), findsOneWidget);
    await tapKey(tester, 'sheet-Outdoors');
    await tester.drag(find.text('Filters'), const Offset(0, 800));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsNothing);
    expect(find.text('4 spots'), findsOneWidget);

    await openSheet(tester);
    expect(find.text('Show spots'), findsOneWidget);
  });

  testWidgets('Clear all resets the feed while the sheet stays open', (
    tester,
  ) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await tapKey(tester, 'sheet-Outdoors');
    await apply(tester);
    expect(find.text('1 spot'), findsOneWidget);

    await openSheet(tester);
    expect(find.text('Show spots'), findsOneWidget);
    await tapKey(tester, 'sheet-clear-all');
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Show spots'), findsOneWidget);
    await tapKey(tester, 'sheet-close');
    expect(find.byKey(const Key('summary-Outdoors')), findsNothing);
    expect(find.text('4 spots'), findsOneWidget);

    await openSheet(tester);
    await tapKey(tester, 'sheet-Creative');
    await tapKey(tester, 'sheet-clear');
    expect(find.text('Show spots'), findsOneWidget);
  });

  testWidgets('summary chip removes only its filter', (tester) async {
    final filters = FilterController()
      ..apply(const FilterState(maxDistance: 2, moods: {'Creative'}));
    await pumpFeed(tester, filters: filters);
    expect(find.text('2 spots'), findsOneWidget);

    await tapKey(tester, 'summary-Within 2 km');
    expect(find.byKey(const Key('summary-Within 2 km')), findsNothing);
    expect(find.byKey(const Key('summary-Creative')), findsOneWidget);
    expect(filters.state.moods, {'Creative'});
    expect(find.text('2 spots'), findsOneWidget);

    await tapKey(tester, 'summary-Creative');
    expect(find.text('4 spots'), findsOneWidget);
  });

  testWidgets('mood and date options appear as chips', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await tapKey(tester, 'sheet-Cozy night');
    await tapKey(tester, 'sheet-Solo friendly');
    await tapKey(tester, 'sheet-Tonight');
    expect(find.text('Show spots'), findsOneWidget);
    await apply(tester);

    for (final l in ['Cozy night', 'Solo friendly', 'Tonight']) {
      expect(find.byKey(Key('summary-$l')), findsOneWidget);
    }
    expect(
      find.text('London · Under £50 · Cozy night, Solo friendly'),
      findsOneWidget,
    );

    await openSheet(tester);
    await tapKey(tester, 'sheet-Tonight');
    await tapKey(tester, 'sheet-Tomorrow');
    await apply(tester);
    expect(find.byKey(const Key('summary-Tonight')), findsNothing);
    expect(find.byKey(const Key('summary-Tomorrow')), findsOneWidget);
  });

  testWidgets('sheet opens from the applied state', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await setSlider(tester, 'sheet-distance', 3);
    await apply(tester);
    expect(find.byKey(const Key('summary-Within 3 km')), findsOneWidget);

    await openSheet(tester);
    expect(find.text('3 km'), findsOneWidget);
    expect(
      tester.widget<Slider>(find.byKey(const Key('sheet-distance'))).value,
      3,
    );
  });

  testWidgets('price presets select, highlight and clear', (tester) async {
    await pumpFeed(tester);
    await openSheet(tester);
    final scheme = AppTheme.light().colorScheme;
    Color? fill(String key) =>
        ((tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: find.byKey(Key(key)),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration)
                as BoxDecoration)
            .color;

    await tapKey(tester, 'price-££');
    expect(find.text('Up to £50'), findsOneWidget);
    expect(fill('price-££'), scheme.onSurface);
    expect(fill('price-£'), scheme.surfaceContainerLowest);
    await tapKey(tester, 'price-Free');
    expect(find.text('Free only'), findsOneWidget);
    expect(find.text('Show spots'), findsOneWidget);
    await apply(tester);
    expect(find.byKey(const Key('summary-Free only')), findsOneWidget);
    expect(find.text('London · Free only · Any mood'), findsOneWidget);

    await openSheet(tester);
    await tapKey(tester, 'price-Free');
    expect(find.text('Show spots'), findsOneWidget);
  });

  testWidgets('zero matches show the empty state; Clear filters resets', (
    tester,
  ) async {
    await pumpFeed(tester);
    await openSheet(tester);
    await tapKey(tester, 'sheet-Outdoors');
    await setSlider(tester, 'sheet-distance', 1);
    expect(find.text('Show spots'), findsOneWidget);
    await apply(tester);

    expect(find.text('No spots match these filters'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('4 spots'), findsOneWidget);
    expect(find.byKey(const Key('summary-Outdoors')), findsNothing);
    expect(find.byKey(const Key('summary-Within 1 km')), findsNothing);
  });

  testWidgets('controls expose semantics labels', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpFeed(tester);
    expect(find.bySemanticsLabel('Filters'), findsOneWidget);
    await openSheet(tester);
    for (final l in [
      'Close filters',
      'Clear all',
      'Clear',
      'Show spots',
      'Creative',
      'Max distance',
      'Max price',
      'Free',
    ]) {
      expect(find.bySemanticsLabel(l), findsWidgets, reason: l);
    }
    semantics.dispose();
  });

  testWidgets('distance and price sliders speak the units they show', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpFeed(tester);
    await openSheet(tester);
    await setSlider(tester, 'sheet-distance', 7);
    expect(find.text('7 km'), findsOneWidget);
    expect(speechOf(tester, 'sheet-distance'), '7 kilometres');
    await setSlider(tester, 'sheet-price', 45);
    expect(find.text('Up to £45'), findsOneWidget);
    expect(speechOf(tester, 'sheet-price'), 'Up to £45');
    semantics.dispose();
  });

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('sheet has no overflow at $width', (tester) async {
      await pumpFeed(tester, width: width);
      await openSheet(tester);
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
