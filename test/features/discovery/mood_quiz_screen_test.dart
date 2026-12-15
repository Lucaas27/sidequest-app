import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_colors.dart';
import 'package:sidequest/core/theme/app_theme.dart';

import '../activities/experience_samples.dart';

import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/presentation/discovery_feed.dart';

late FilterController filters;

Future<void> pumpApp(
  WidgetTester tester, {
  double width = 390,
  double textScale = 1,
  FilterState start = const FilterState(),
  ThemeData? theme,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  filters = FilterController()..apply(start);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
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

Future<void> openQuiz(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Take quiz'));
  // A sliver list needs a frame before the new scroll position is laid out.
  await tester.pump();
  await tester.tap(find.text('Take quiz'));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

double progress(WidgetTester tester) => tester
    .widget<LinearProgressIndicator>(find.byKey(const Key('quiz-progress')))
    .value!;

String count(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('quiz-count'))).data!;

bool onQuiz() => find.text('Quick Match').evaluate().isNotEmpty;

void main() {
  testWidgets('opens with copy, cards, Back and Skip', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    for (final t in [
      'Quick Match',
      "What's your vibe right now?",
      'Pick one or two moods to tailor nearby activities.',
      'Creative',
      'Pottery, zines, cooking',
      'Outdoors',
      'Kayaks, trails, sunsets',
      'Nightlife',
      'Vinyl bars, indie gigs',
      'Chill & Solo',
      'Cafes, galleries, walks',
      'Skip',
      'Next',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.byKey(const Key('quiz-back')), findsOneWidget);
  });

  testWidgets('at most two moods stay selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    await openQuiz(tester);
    await tapText(tester, 'Creative');
    await tapText(tester, 'Outdoors');
    await tapText(tester, 'Nightlife');
    bool selected(String l) =>
        tester
            .getSemantics(find.bySemanticsLabel(l))
            .getSemanticsData()
            .flagsCollection
            .isSelected ==
        Tristate.isTrue;
    expect(selected('Creative'), isTrue);
    expect(selected('Outdoors'), isTrue);
    expect(selected('Nightlife'), isFalse);
    expect(selected('Chill & Solo'), isFalse);
    semantics.dispose();
  });

  testWidgets('steps run mood, budget, distance', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    await tapText(tester, 'Next');
    expect(find.text('Budget per person'), findsOneWidget);
    for (final c in ['Free', 'Under £25', '£25 – £60', 'Splurge (£60+)']) {
      expect(find.text(c), findsOneWidget);
    }
    await tapText(tester, 'Next');
    expect(find.text('How far from London?'), findsOneWidget);
    expect(find.text('GPS active'), findsOneWidget);
    for (final c in ['Walking (1 km)', 'Nearby (5 km)', 'Citywide (15 km)']) {
      expect(find.text(c), findsOneWidget);
    }
    expect(find.text('Show spots'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('finishing applies answers and Discover shows them', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.textContaining('Any mood'), findsWidgets);
    await openQuiz(tester);
    await tapText(tester, 'Creative');
    await tapText(tester, 'Next');
    await tapText(tester, 'Under £25');
    await tapText(tester, 'Next');
    await tapText(tester, 'Walking (1 km)');
    await tapText(tester, 'Show spots');
    expect(onQuiz(), isFalse);
    expect(filters.state.moods, {'Creative'});
    expect(filters.state.maxPrice, 25);
    expect(filters.state.maxDistance, 1);
    expect(find.textContaining('Any mood'), findsNothing);
    expect(find.textContaining('Creative'), findsWidgets);
  });

  testWidgets('chips deselect on a second tap', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    await tapText(tester, 'Next');
    await tapText(tester, 'Free');
    await tapText(tester, 'Free');
    await tapText(tester, 'Next');
    await tapText(tester, 'Show spots');
    expect(filters.state.isDefault, isTrue);
  });

  testWidgets('Back on step 1 leaves filters, on step 2 keeps answers', (
    tester,
  ) async {
    await pumpApp(tester);
    await openQuiz(tester);
    await tapText(tester, 'Creative');
    await tapKey(tester, 'quiz-back');
    expect(onQuiz(), isFalse);
    expect(filters.state.isDefault, isTrue);

    await openQuiz(tester);
    expect(progress(tester), closeTo(1 / 3, 0.001));
    await tapText(tester, 'Creative');
    await tapText(tester, 'Next');
    await tapKey(tester, 'quiz-back');
    expect(find.text("What's your vibe right now?"), findsOneWidget);
    expect(progress(tester), closeTo(1 / 3, 0.001));
    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    await tapText(tester, 'Show spots');
    expect(filters.state.moods, {'Creative'});
  });

  testWidgets('system back steps back, then leaves', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    await tapText(tester, 'Next');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text("What's your vibe right now?"), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(onQuiz(), isFalse);
  });

  testWidgets('skipping every step leaves a non-default state alone', (
    tester,
  ) async {
    const start = FilterState(moods: {'Outdoors'}, maxPrice: 60);
    await pumpApp(tester, start: start);
    await openQuiz(tester);
    for (var i = 0; i < 3; i++) {
      await tapKey(tester, 'quiz-skip');
    }
    expect(onQuiz(), isFalse);
    expect(filters.state, start);
  });

  testWidgets('answering only mood keeps price and neighbourhoods', (
    tester,
  ) async {
    const start = FilterState(
      moods: {'Outdoors'},
      maxPrice: 60,
      neighbourhoods: {'Soho'},
      when: 'Tonight',
    );
    await pumpApp(tester, start: start);
    await openQuiz(tester);
    await tapText(tester, 'Creative');
    await tapText(tester, 'Next');
    await tapKey(tester, 'quiz-skip');
    await tapKey(tester, 'quiz-skip');
    expect(filters.state, start.copyWith(moods: {'Creative'}));
  });

  testWidgets('Skip and Back work on every step', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    for (var step = 0; step < 3; step++) {
      expect(find.byKey(const Key('quiz-skip')), findsOneWidget);
      expect(find.byKey(const Key('quiz-back')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('quiz-skip'))).height,
        greaterThanOrEqualTo(44),
      );
      expect(
        tester.getSize(find.byKey(const Key('quiz-back'))).height,
        greaterThanOrEqualTo(44),
      );
      if (step < 2) await tapKey(tester, 'quiz-skip');
    }
    await tapKey(tester, 'quiz-back');
    await tapKey(tester, 'quiz-back');
    await tapKey(tester, 'quiz-back');
    expect(onQuiz(), isFalse);
  });

  testWidgets('match count follows the would-be filter', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    final all = (await const ExperienceSampleRepository().getActivities());
    expect(count(tester), '${all.length} spots match');
    await tapText(tester, 'Outdoors');
    final outdoors = all
        .where(const FilterState(moods: {'Outdoors'}).matches)
        .length;
    expect(outdoors, lessThan(all.length));
    expect(
      count(tester),
      outdoors == 1 ? '1 spot matches' : '$outdoors spots match',
    );
    await tapText(tester, 'Outdoors');
    expect(count(tester), '${all.length} spots match');
    expect(find.text('Updated live'), findsOneWidget);
  });

  testWidgets('progress is 1/3, 2/3, 1', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    expect(progress(tester), closeTo(1 / 3, 0.001));
    await tapText(tester, 'Next');
    expect(progress(tester), closeTo(2 / 3, 0.001));
    await tapText(tester, 'Next');
    expect(progress(tester), 1);
  });

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('primary button sits at the right edge at $width', (
      tester,
    ) async {
      await pumpApp(tester, width: width);
      await openQuiz(tester);
      final button = tester.getRect(find.byKey(const Key('quiz-primary')));
      expect(button.right, closeTo(width - 20, 8));
      await tapText(tester, 'Next');
      await tapText(tester, 'Next');
      final last = tester.getRect(find.byKey(const Key('quiz-primary')));
      expect(last.right, closeTo(width - 20, 8));
    });
  }

  testWidgets('mood card hover uses the surface token', (tester) async {
    await pumpApp(tester);
    await openQuiz(tester);
    final ink = tester.widget<InkWell>(
      find.byKey(const Key('quiz-mood-Creative')),
    );
    expect(
      ink.overlayColor!.resolve({WidgetState.hovered}),
      AppColors.surfaceContainerLow,
    );
  });

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('no overflow at $width and 2x text', (tester) async {
      await pumpApp(tester, width: width, textScale: 2);
      tester.takeException();
      await openQuiz(tester);
      for (var i = 0; i < 3; i++) {
        final e = tester.takeException();
        expect(e, isNull, reason: 'step $i');
        expect(find.byKey(const Key('quiz-primary')), findsOneWidget);
        await tapKey(tester, 'quiz-primary');
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('quiz uses the dark tokens in the dark theme', (tester) async {
    final dark = AppTheme.dark().colorScheme;
    await pumpApp(tester, theme: AppTheme.dark());
    await openQuiz(tester);
    final card = tester.widget<Material>(
      find
          .ancestor(
            of: find.byKey(const Key('quiz-mood-Creative')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(card.color, dark.surfaceContainerLowest);
    final ink = tester.widget<InkWell>(
      find.byKey(const Key('quiz-mood-Creative')),
    );
    expect(
      ink.overlayColor!.resolve({WidgetState.hovered}),
      dark.surfaceContainerLow,
    );
    final next = tester.widget<Material>(
      find
          .ancestor(
            of: find.byKey(const Key('quiz-primary')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(next.color, dark.primary);
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('quiz-primary')),
        matching: find.text('Next'),
      ),
    );
    expect(label.style?.color, dark.onPrimary);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('quiz-progress')),
    );
    expect(bar.color, dark.primary);
    expect(bar.backgroundColor, dark.surfaceContainer);
  });
}
