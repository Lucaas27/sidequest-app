/// Validates raw quest JSON against the schema in PRODUCT.md.
/// Pure Dart, no Flutter imports.
library;

import 'quest_attributes.dart';

/// One reason a quest failed validation.
class QuestValidationIssue {
  const QuestValidationIssue({required this.field, required this.message});

  /// The quest field at fault, such as `category` or `durationMinutes`.
  final String field;

  /// A plain-English reason the field was rejected.
  final String message;

  @override
  String toString() => '$field: $message';
}

/// The outcome of validating one quest. Valid when [issues] is empty.
class QuestValidationResult {
  const QuestValidationResult(this.issues);

  final List<QuestValidationIssue> issues;

  bool get isValid => issues.isEmpty;
}

/// Checks a decoded quest object (a `Map` from `jsonDecode`) against the
/// schema. Reports every problem it finds, not just the first.
class QuestValidator {
  const QuestValidator();

  static const _mapsQueryField = 'mapsQuery';

  QuestValidationResult validate(Object? json) {
    if (json is! Map<String, Object?>) {
      return const QuestValidationResult([
        QuestValidationIssue(
          field: 'quest',
          message: 'Quest must be a JSON object.',
        ),
      ]);
    }

    final issues = <QuestValidationIssue>[];

    _requireNonEmptyString(json, 'id', issues);
    _requireNonEmptyString(json, 'title', issues);
    _requireNonEmptyString(json, 'description', issues);

    final category = _requireChoice(
      json,
      'category',
      QuestCategory.values.map((value) => value.wireValue),
      issues,
    );

    _validateDuration(json, issues);
    _requireChoice(
      json,
      'costTier',
      CostTier.values.map((value) => value.wireValue),
      issues,
    );
    _validateMoodTags(json, issues);
    _validateBonusChallenge(json, issues);
    _validateMapsQuery(json, category, issues);

    return QuestValidationResult(issues);
  }

  void _requireNonEmptyString(
    Map<String, Object?> json,
    String field,
    List<QuestValidationIssue> issues,
  ) {
    final value = json[field];
    if (value is! String || value.trim().isEmpty) {
      issues.add(
        QuestValidationIssue(
          field: field,
          message: '$field must be a non-empty string.',
        ),
      );
    }
  }

  /// Returns the value when it is one of [allowed], otherwise null.
  String? _requireChoice(
    Map<String, Object?> json,
    String field,
    Iterable<String> allowed,
    List<QuestValidationIssue> issues,
  ) {
    final value = json[field];
    final options = allowed.toList();
    if (value is! String) {
      issues.add(
        QuestValidationIssue(
          field: field,
          message: '$field must be one of: ${options.join(', ')}.',
        ),
      );
      return null;
    }
    if (!options.contains(value)) {
      issues.add(
        QuestValidationIssue(
          field: field,
          message: 'Unknown $field "$value". Allowed: ${options.join(', ')}.',
        ),
      );
      return null;
    }
    return value;
  }

  void _validateDuration(
    Map<String, Object?> json,
    List<QuestValidationIssue> issues,
  ) {
    const field = 'durationMinutes';
    final range = json[field];
    if (range is! Map<String, Object?>) {
      issues.add(
        const QuestValidationIssue(
          field: field,
          message: 'durationMinutes must be an object with min and max.',
        ),
      );
      return;
    }

    final min = range['min'];
    final max = range['max'];
    if (min is! int || max is! int) {
      issues.add(
        const QuestValidationIssue(
          field: field,
          message: 'durationMinutes min and max must be whole numbers.',
        ),
      );
      return;
    }
    if (min < 1) {
      issues.add(
        const QuestValidationIssue(
          field: field,
          message: 'durationMinutes min must be at least 1.',
        ),
      );
    }
    if (max < min) {
      issues.add(
        QuestValidationIssue(
          field: field,
          message:
              'durationMinutes max ($max) must not be less than min ($min).',
        ),
      );
    }
  }

  void _validateMoodTags(
    Map<String, Object?> json,
    List<QuestValidationIssue> issues,
  ) {
    const field = 'moodTags';
    final tags = json[field];
    if (tags is! List<Object?> || tags.isEmpty) {
      issues.add(
        const QuestValidationIssue(
          field: field,
          message: 'moodTags must be a non-empty list.',
        ),
      );
      return;
    }

    final allowed = MoodTag.values.map((tag) => tag.wireValue).toList();
    for (final tag in tags) {
      if (tag is! String || !allowed.contains(tag)) {
        issues.add(
          QuestValidationIssue(
            field: field,
            message: 'Unknown mood tag "$tag". Allowed: ${allowed.join(', ')}.',
          ),
        );
      }
    }
  }

  void _validateBonusChallenge(
    Map<String, Object?> json,
    List<QuestValidationIssue> issues,
  ) {
    const field = 'bonusChallenge';
    final value = json[field];
    if (value != null && value is! String) {
      issues.add(
        const QuestValidationIssue(
          field: field,
          message: 'bonusChallenge must be a string when present.',
        ),
      );
    }
  }

  void _validateMapsQuery(
    Map<String, Object?> json,
    String? category,
    List<QuestValidationIssue> issues,
  ) {
    final value = json[_mapsQueryField];
    final isExplore = category == QuestCategory.explore.wireValue;

    if (isExplore) {
      if (value is! String || value.trim().isEmpty) {
        issues.add(
          const QuestValidationIssue(
            field: _mapsQueryField,
            message: 'Explore quests must have a non-empty mapsQuery.',
          ),
        );
      }
      return;
    }

    if (value != null) {
      issues.add(
        const QuestValidationIssue(
          field: _mapsQueryField,
          message: 'mapsQuery is only allowed on Explore quests.',
        ),
      );
    }
  }
}
