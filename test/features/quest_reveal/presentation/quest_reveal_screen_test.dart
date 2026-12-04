import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_reveal_screen.dart';
import 'package:sidequest/features/quests/domain/quest.dart';

import '../sample_reveal_quest.dart';

const _longTitle =
    'Hunt down the most unexpectedly delicious street snack in the whole '
    'city and vote on it together';

Widget _app({
  required Quest quest,
  double textScale = 1,
  VoidCallback? onAccept,
  VoidCallback? onSave,
  VoidCallback? onSkip,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: QuestRevealScreen(
        quest: quest,
        onAccept: onAccept ?? () {},
        onSave: onSave ?? () {},
        onSkip: onSkip ?? () {},
      ),
    ),
  );
}

void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('shows every Quest Reveal section', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(quest: sampleRevealQuest()));

    expect(find.text('Film school night'), findsOneWidget);
    expect(
      find.text('Choose a film neither of you has seen. Guess the ending.'),
      findsOneWidget,
    );
    expect(find.text('45–75 min'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Playful'), findsOneWidget);
    expect(find.text('Creative'), findsOneWidget);
    expect(find.text('Bonus'), findsOneWidget);
    expect(
      find.text('Guess the ending out loud before the credits.'),
      findsOneWidget,
    );
    expect(find.text('Accept'), findsOneWidget);
    expect(find.byTooltip('Save'), findsOneWidget);
    expect(find.text('Show me another'), findsOneWidget);
  });

  testWidgets('hides the bonus block when there is no bonus', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      _app(quest: sampleRevealQuest(bonusChallenge: null)),
    );

    expect(find.text('Bonus'), findsNothing);
  });

  testWidgets('each action calls its own callback once', (tester) async {
    _usePhoneSize(tester);
    var accepted = 0;
    var saved = 0;
    var skipped = 0;
    await tester.pumpWidget(
      _app(
        quest: sampleRevealQuest(),
        onAccept: () => accepted++,
        onSave: () => saved++,
        onSkip: () => skipped++,
      ),
    );

    await tester.tap(find.text('Accept'));
    await tester.tap(find.byTooltip('Save'));
    await tester.tap(find.text('Show me another'));
    await tester.pump();

    expect(accepted, 1);
    expect(saved, 1);
    expect(skipped, 1);
  });

  testWidgets('long title wraps without overflow at 100% text scale', (
    tester,
  ) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(quest: sampleRevealQuest(title: _longTitle)));
    await tester.pumpAndSettle();

    expect(find.text(_longTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long title wraps without overflow at 200% text scale', (
    tester,
  ) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      _app(quest: sampleRevealQuest(title: _longTitle), textScale: 2),
    );
    await tester.pumpAndSettle();

    expect(find.text(_longTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long title does not overflow at 200% on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(quest: sampleRevealQuest(title: _longTitle), textScale: 2),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
