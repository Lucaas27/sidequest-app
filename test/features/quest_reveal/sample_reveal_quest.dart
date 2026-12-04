import 'package:sidequest/features/quests/domain/quest.dart';
import 'package:sidequest/features/quests/domain/quest_attributes.dart';

/// A sample quest for Quest Reveal tests. Pass `bonusChallenge: null` to
/// test the card without a bonus block. Give each quest in a list its own
/// `id`, because the flow keys cards by id.
Quest sampleRevealQuest({
  String id = 'sample-reveal',
  String title = 'Film school night',
  String? bonusChallenge = 'Guess the ending out loud before the credits.',
}) {
  return Quest(
    id: id,
    title: title,
    description: 'Choose a film neither of you has seen. Guess the ending.',
    category: QuestCategory.anywhere,
    duration: const DurationRange(minMinutes: 45, maxMinutes: 75),
    costTier: CostTier.free,
    moodTags: const [MoodTag.playful, MoodTag.creative],
    bonusChallenge: bonusChallenge,
  );
}
