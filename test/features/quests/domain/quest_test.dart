import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/quests/domain/quest.dart';
import 'package:sidequest/features/quests/domain/quest_attributes.dart';

void main() {
  const fixturePath = 'test/features/quests/fixtures/sample_quests.json';

  List<Map<String, dynamic>> readFixture() {
    final raw = File(fixturePath).readAsStringSync();
    return (jsonDecode(raw) as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  group('sample quest fixture', () {
    test('loads ten quests into Quest objects', () {
      final quests = readFixture().map(Quest.fromJson).toList();

      expect(quests, hasLength(10));
      expect(quests.map((quest) => quest.id).toSet(), hasLength(10));
    });

    test('covers both categories', () {
      final quests = readFixture().map(Quest.fromJson).toList();

      expect(
        quests.where((q) => q.category == QuestCategory.anywhere),
        isNotEmpty,
      );
      expect(
        quests.where((q) => q.category == QuestCategory.explore),
        isNotEmpty,
      );
    });

    test('uses only the seven approved mood tags', () {
      final approved = {
        'chilled',
        'playful',
        'adventurous',
        'romantic',
        'curious',
        'creative',
        'energetic',
      };
      final quests = readFixture().map(Quest.fromJson);

      for (final quest in quests) {
        expect(quest.moodTags, isNotEmpty, reason: quest.id);
        for (final tag in quest.moodTags) {
          expect(approved, contains(tag.wireValue), reason: quest.id);
        }
      }
    });

    test('gives Explore quests a mapsQuery and Anywhere quests none', () {
      final quests = readFixture().map(Quest.fromJson);

      for (final quest in quests) {
        if (quest.category == QuestCategory.explore) {
          expect(quest.mapsQuery, isNotEmpty, reason: quest.id);
        } else {
          expect(quest.mapsQuery, isNull, reason: quest.id);
        }
      }
    });
  });

  group('Quest', () {
    Quest buildQuest({List<MoodTag> moodTags = const [MoodTag.chilled]}) {
      return Quest(
        id: 'test-quest',
        title: 'Test',
        description: 'A test quest.',
        category: QuestCategory.anywhere,
        duration: const DurationRange(minMinutes: 10, maxMinutes: 20),
        costTier: CostTier.free,
        moodTags: moodTags,
      );
    }

    test('parses every schema field from JSON', () {
      final quest = Quest.fromJson(readFixture()[5]);

      expect(quest.id, 'explore-independent-coffee');
      expect(quest.category, QuestCategory.explore);
      expect(quest.duration.minMinutes, 45);
      expect(quest.duration.maxMinutes, 60);
      expect(quest.costTier, CostTier.low);
      expect(quest.moodTags, [MoodTag.chilled, MoodTag.curious]);
      expect(quest.bonusChallenge, isNull);
      expect(quest.mapsQuery, 'independent coffee shop');
    });

    test('round-trips through toJson', () {
      for (final json in readFixture()) {
        final quest = Quest.fromJson(json);
        expect(Quest.fromJson(quest.toJson()), quest);
      }
    });

    test('compares by value', () {
      expect(buildQuest(), buildQuest());
      expect(buildQuest().hashCode, buildQuest().hashCode);
      expect(
        buildQuest(),
        isNot(buildQuest(moodTags: const [MoodTag.energetic])),
      );
    });

    test('copies mood tags so outside edits cannot change it', () {
      final tags = <MoodTag>[MoodTag.chilled];
      final quest = buildQuest(moodTags: tags);

      tags.add(MoodTag.energetic);

      expect(quest.moodTags, [MoodTag.chilled]);
      expect(
        () => quest.moodTags.add(MoodTag.energetic),
        throwsUnsupportedError,
      );
    });

    test('rejects a mood tag outside the vocabulary', () {
      expect(() => MoodTag.fromWireValue('sleepy'), throwsFormatException);
    });
  });
}
