import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_reveal_screen.dart';

import '../sample_reveal_quest.dart';

// Golden test. Runs only with --dart-define=RUN_GOLDENS=true, so default
// `flutter test` in CI never compares pixels. No baseline is committed:
// the first baseline needs the user's approval in the PR (`golden` label).
const bool _runGoldens = bool.fromEnvironment('RUN_GOLDENS');

Future<void> _loadAppFonts() async {
  final spaceGrotesk = FontLoader('SpaceGrotesk');
  spaceGrotesk.addFont(rootBundle.load('assets/fonts/SpaceGrotesk[wght].ttf'));
  final inter = FontLoader('Inter');
  inter.addFont(rootBundle.load('assets/fonts/Inter[opsz,wght].ttf'));
  await spaceGrotesk.load();
  await inter.load();
}

Widget _app() {
  return MaterialApp(
    theme: AppTheme.light(),
    home: QuestRevealScreen(
      quest: sampleRevealQuest(),
      onAccept: () {},
      onSave: () {},
      onSkip: () {},
    ),
  );
}

void main() {
  testWidgets('Quest Reveal matches the approved baseline', (tester) async {
    if (!_runGoldens) return;

    await _loadAppFonts();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(QuestRevealScreen),
      matchesGoldenFile('goldens/quest_reveal_screen.png'),
    );
  });
}
