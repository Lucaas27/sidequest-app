import '../domain/quest.dart';
import '../domain/quest_attributes.dart';

/// Sample quests for the Discover to Quest Reveal path. Replaced by the
/// bundled JSON dataset when that loader lands.
List<Quest> sampleQuests() {
  return [
    Quest(
      id: 'anywhere-sofa-film-school',
      title: 'Film school night',
      description:
          'Choose a film neither of you has seen. Before pressing play, '
          'each person guesses the ending in one sentence.',
      category: QuestCategory.anywhere,
      duration: const DurationRange(minMinutes: 90, maxMinutes: 120),
      costTier: CostTier.free,
      moodTags: const [MoodTag.chilled, MoodTag.curious],
    ),
    Quest(
      id: 'anywhere-blind-recipe',
      title: 'Blind recipe swap',
      description:
          'Pick one ingredient each from the cupboard without looking. '
          'Cook a simple dish using both picks.',
      category: QuestCategory.anywhere,
      duration: const DurationRange(minMinutes: 45, maxMinutes: 75),
      costTier: CostTier.free,
      moodTags: const [MoodTag.playful, MoodTag.creative],
      bonusChallenge:
          'Serve it with a made-up name and a short menu description.',
    ),
    Quest(
      id: 'anywhere-ten-minute-sprint',
      title: 'Ten-minute tidy sprint',
      description:
          'Set a timer for ten minutes. Clear one shared space together, '
          'then choose a reward you both agree on.',
      category: QuestCategory.anywhere,
      duration: const DurationRange(minMinutes: 10, maxMinutes: 20),
      costTier: CostTier.free,
      moodTags: const [MoodTag.energetic, MoodTag.playful],
    ),
  ];
}
