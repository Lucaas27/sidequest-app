import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_motion.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_reveal_flow.dart';
import 'package:sidequest/features/quests/domain/quest.dart';

import '../sample_reveal_quest.dart';

Widget _app({required List<Quest> quests, bool reduceMotion = false}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: QuestRevealFlow(quests: quests),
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
  final first = sampleRevealQuest(id: 'first', title: 'First quest');
  final second = sampleRevealQuest(id: 'second', title: 'Second quest');

  testWidgets('skip shows the next quest', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(quests: [first, second]));

    await tester.tap(find.text('Show me another'));
    await tester.pumpAndSettle();

    expect(find.text('Second quest'), findsOneWidget);
    expect(find.text('First quest'), findsNothing);
  });

  testWidgets('skip wraps back to the first quest', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(quests: [first, second]));

    await tester.tap(find.text('Show me another'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show me another'));
    await tester.pumpAndSettle();

    expect(find.text('First quest'), findsOneWidget);
  });

  testWidgets('skip uses the skip transition duration', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(quests: [first, second]));

    final switcher = tester.widget<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switcher.duration, AppMotion.skip);
  });

  testWidgets('reduced motion makes skip instant', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_app(quests: [first, second], reduceMotion: true));

    final switcher = tester.widget<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switcher.duration, Duration.zero);

    await tester.tap(find.text('Show me another'));
    await tester.pumpAndSettle();

    expect(find.text('Second quest'), findsOneWidget);
    expect(find.text('First quest'), findsNothing);
  });
}
