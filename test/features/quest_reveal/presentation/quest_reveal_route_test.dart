import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/core/theme/app_motion.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_reveal_route.dart';

import '../sample_reveal_quest.dart';

void main() {
  test('reveal route uses the reveal duration', () {
    final route = questRevealRoute(
      quests: [sampleRevealQuest()],
      reduceMotion: false,
    );

    expect(route.transitionDuration, AppMotion.reveal);
    expect(route.reverseTransitionDuration, AppMotion.reveal);
  });

  test('reduced motion makes the reveal route instant', () {
    final route = questRevealRoute(
      quests: [sampleRevealQuest()],
      reduceMotion: true,
    );

    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
  });
}
