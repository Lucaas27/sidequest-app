import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';
import 'package:sidequest/features/discovery/presentation/activity_card.dart';
import 'package:sidequest/features/discovery/presentation/activity_detail_screen.dart';
import 'package:sidequest/features/discovery/presentation/saved_spots_screen.dart';
import 'package:sidequest/features/map/presentation/map_explorer_screen.dart';

import 'bare_activity.dart';

const _hiddenTexts = [
  'Duration',
  'Group size',
  'Skill level',
  'Verified host',
  'Pick a time',
  'spots left',
  '/ person',
  'null',
];

void _expectNoEmptyFacts(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  for (final text in _hiddenTexts) {
    expect(find.textContaining(text), findsNothing, reason: text);
  }
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: home));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('card hides null facts', (tester) async {
    await _pump(
      tester,
      Scaffold(
        body: ActivityCard(
          activity: bareActivity,
          favourite: false,
          onTap: () {},
          onToggleFavourite: () {},
        ),
      ),
    );

    expect(find.text('Bare minimum walk'), findsOneWidget);
    expect(find.text('1.5 mi · Old Town'), findsOneWidget);
    expect(find.textContaining('Up to'), findsNothing);
    expect(find.textContaining(r'$'), findsNothing);
    _expectNoEmptyFacts(tester);
  });

  testWidgets('detail hides null facts', (tester) async {
    await _pump(tester, const ActivityDetailScreen(activity: bareActivity));

    expect(find.text('Bare minimum walk'), findsOneWidget);
    expect(find.text('Hosted by Town Walks'), findsOneWidget);
    expect(find.textContaining('Included'), findsNothing);
    expect(find.textContaining("What's included"), findsNothing);
    expect(find.textContaining(r'$'), findsNothing);
    _expectNoEmptyFacts(tester);
  });

  testWidgets('saved hides null facts', (tester) async {
    final saved = SavedController()..toggle(bareActivity);
    await _pump(tester, Scaffold(body: SavedSpotsScreen(saved: saved)));

    expect(find.byKey(const Key('saved-card-bare')), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
    _expectNoEmptyFacts(tester);
  });

  testWidgets('map pin and card hide null facts', (tester) async {
    await _pump(
      tester,
      MapExplorerScreen(
        repository: const BareRepository(),
        filters: FilterController(),
        saved: SavedController(),
      ),
    );

    expect(find.byKey(const Key('pin-bare')), findsOneWidget);
    expect(find.byKey(const Key('selectedCard')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('selectedCard')),
        matching: find.textContaining(r'$'),
      ),
      findsNothing,
    );
    expect(find.text('Free'), findsNothing);
    _expectNoEmptyFacts(tester);
  });
}
