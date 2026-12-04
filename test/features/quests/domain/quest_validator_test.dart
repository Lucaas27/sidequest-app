import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/quests/domain/quest_validator.dart';

void main() {
  const validator = QuestValidator();

  Map<String, Object?> anywhereQuest() => {
    'id': 'anywhere-test',
    'title': 'Test quest',
    'description': 'Do a small thing together.',
    'category': 'anywhere',
    'durationMinutes': {'min': 30, 'max': 45},
    'costTier': 'free',
    'moodTags': ['chilled', 'curious'],
  };

  Map<String, Object?> exploreQuest() => {
    'id': 'explore-test',
    'title': 'Explore test',
    'description': 'Find a quiet place to talk.',
    'category': 'explore',
    'durationMinutes': {'min': 60, 'max': 90},
    'costTier': 'low',
    'moodTags': ['romantic'],
    'mapsQuery': 'cafe near me',
  };

  List<String> fieldsOf(QuestValidationResult result) =>
      result.issues.map((issue) => issue.field).toList();

  group('valid quests', () {
    test('accepts a valid Anywhere quest', () {
      final result = validator.validate(anywhereQuest());

      expect(result.isValid, isTrue);
      expect(result.issues, isEmpty);
    });

    test('accepts a valid Explore quest with mapsQuery', () {
      expect(validator.validate(exploreQuest()).isValid, isTrue);
    });

    test('accepts optional bonusChallenge and null bonusChallenge', () {
      final withBonus = anywhereQuest()..['bonusChallenge'] = 'Extra step.';
      final withNull = anywhereQuest()..['bonusChallenge'] = null;

      expect(validator.validate(withBonus).isValid, isTrue);
      expect(validator.validate(withNull).isValid, isTrue);
    });

    test('accepts every quest in the sample fixture', () {
      final raw = File('test/features/quests/fixtures/sample_quests.json')
          .readAsStringSync();
      final quests = jsonDecode(raw) as List<dynamic>;

      for (final quest in quests) {
        final result = validator.validate(quest);
        expect(result.issues, isEmpty, reason: quest.toString());
      }
    });
  });

  group('categories', () {
    test('rejects an unknown category', () {
      final quest = anywhereQuest()..['category'] = 'city';
      final result = validator.validate(quest);

      expect(result.isValid, isFalse);
      expect(fieldsOf(result), ['category']);
      expect(result.issues.single.message, contains('"city"'));
    });
  });

  group('mood tags', () {
    test('rejects a tag outside the approved vocabulary', () {
      final quest = anywhereQuest()..['moodTags'] = ['chilled', 'sleepy'];
      final result = validator.validate(quest);

      expect(fieldsOf(result), ['moodTags']);
      expect(result.issues.single.message, contains('"sleepy"'));
    });

    test('reports each invalid tag', () {
      final quest = anywhereQuest()..['moodTags'] = ['sleepy', 'bored'];

      expect(validator.validate(quest).issues, hasLength(2));
    });

    test('rejects an empty tag list', () {
      final quest = anywhereQuest()..['moodTags'] = <String>[];

      expect(fieldsOf(validator.validate(quest)), ['moodTags']);
    });

    test('rejects a non-string tag', () {
      final quest = anywhereQuest()..['moodTags'] = [42];

      expect(fieldsOf(validator.validate(quest)), ['moodTags']);
    });
  });

  group('duration', () {
    test('rejects min greater than max', () {
      final quest = anywhereQuest()
        ..['durationMinutes'] = {'min': 60, 'max': 30};
      final result = validator.validate(quest);

      expect(fieldsOf(result), ['durationMinutes']);
      expect(result.issues.single.message, contains('must not be less'));
    });

    test('rejects a minimum below 1', () {
      final quest = anywhereQuest()
        ..['durationMinutes'] = {'min': 0, 'max': 30};

      expect(fieldsOf(validator.validate(quest)), ['durationMinutes']);
    });

    test('rejects non-integer values', () {
      final quest = anywhereQuest()
        ..['durationMinutes'] = {'min': 30.5, 'max': 45};

      expect(fieldsOf(validator.validate(quest)), ['durationMinutes']);
    });

    test('rejects a missing duration object', () {
      final quest = anywhereQuest()..remove('durationMinutes');

      expect(fieldsOf(validator.validate(quest)), ['durationMinutes']);
    });

    test('accepts min equal to max', () {
      final quest = anywhereQuest()
        ..['durationMinutes'] = {'min': 30, 'max': 30};

      expect(validator.validate(quest).isValid, isTrue);
    });
  });

  group('cost tier', () {
    test('rejects an unknown cost tier', () {
      final quest = anywhereQuest()..['costTier'] = 'premium';

      expect(fieldsOf(validator.validate(quest)), ['costTier']);
    });
  });

  group('mapsQuery', () {
    test('rejects an Explore quest without mapsQuery', () {
      final quest = exploreQuest()..remove('mapsQuery');
      final result = validator.validate(quest);

      expect(fieldsOf(result), ['mapsQuery']);
      expect(result.issues.single.message, contains('Explore'));
    });

    test('rejects an Explore quest with a blank mapsQuery', () {
      final quest = exploreQuest()..['mapsQuery'] = '   ';

      expect(fieldsOf(validator.validate(quest)), ['mapsQuery']);
    });

    test('rejects mapsQuery on an Anywhere quest', () {
      final quest = anywhereQuest()..['mapsQuery'] = 'cafe near me';
      final result = validator.validate(quest);

      expect(fieldsOf(result), ['mapsQuery']);
      expect(result.issues.single.message, contains('only allowed'));
    });
  });

  group('required text fields', () {
    for (final field in ['id', 'title', 'description']) {
      test('rejects a missing $field', () {
        final quest = anywhereQuest()..remove(field);

        expect(fieldsOf(validator.validate(quest)), [field]);
      });

      test('rejects a blank $field', () {
        final quest = anywhereQuest()..[field] = '  ';

        expect(fieldsOf(validator.validate(quest)), [field]);
      });
    }

    test('rejects a non-string bonusChallenge', () {
      final quest = anywhereQuest()..['bonusChallenge'] = 3;

      expect(fieldsOf(validator.validate(quest)), ['bonusChallenge']);
    });
  });

  group('whole-object input', () {
    test('rejects a value that is not a JSON object', () {
      final result = validator.validate(['not', 'a', 'quest']);

      expect(fieldsOf(result), ['quest']);
    });

    test('reports every problem, not just the first', () {
      final quest = anywhereQuest()
        ..['category'] = 'city'
        ..['costTier'] = 'premium'
        ..['moodTags'] = ['sleepy'];

      expect(validator.validate(quest).issues, hasLength(3));
    });
  });
}
