/// The Quest model. Pure Dart, no Flutter imports.
library;

import 'quest_attributes.dart';

/// One small adventure from the bundled dataset.
///
/// Immutable. Lists are copied on the way in and cannot be changed.
class Quest {
  Quest({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.duration,
    required this.costTier,
    required Iterable<MoodTag> moodTags,
    this.bonusChallenge,
    this.mapsQuery,
  }) : moodTags = List.unmodifiable(moodTags);

  factory Quest.fromJson(Map<String, dynamic> json) {
    return Quest(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: QuestCategory.fromWireValue(json['category'] as String),
      duration: DurationRange.fromJson(
        json['durationMinutes'] as Map<String, dynamic>,
      ),
      costTier: CostTier.fromWireValue(json['costTier'] as String),
      moodTags: (json['moodTags'] as List<dynamic>).map(
        (tag) => MoodTag.fromWireValue(tag as String),
      ),
      bonusChallenge: json['bonusChallenge'] as String?,
      mapsQuery: json['mapsQuery'] as String?,
    );
  }

  final String id;
  final String title;
  final String description;
  final QuestCategory category;

  /// Duration range in minutes (`durationMinutes` in the dataset).
  final DurationRange duration;
  final CostTier costTier;
  final List<MoodTag> moodTags;

  /// Optional extra challenge for those who want one.
  final String? bonusChallenge;

  /// "Near me" Maps search text. Used by Explore quests only.
  final String? mapsQuery;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category.wireValue,
    'durationMinutes': duration.toJson(),
    'costTier': costTier.wireValue,
    'moodTags': [for (final tag in moodTags) tag.wireValue],
    if (bonusChallenge != null) 'bonusChallenge': bonusChallenge,
    if (mapsQuery != null) 'mapsQuery': mapsQuery,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Quest ||
        other.id != id ||
        other.title != title ||
        other.description != description ||
        other.category != category ||
        other.duration != duration ||
        other.costTier != costTier ||
        other.bonusChallenge != bonusChallenge ||
        other.mapsQuery != mapsQuery ||
        other.moodTags.length != moodTags.length) {
      return false;
    }
    for (var i = 0; i < moodTags.length; i++) {
      if (other.moodTags[i] != moodTags[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    category,
    duration,
    costTier,
    Object.hashAll(moodTags),
    bonusChallenge,
    mapsQuery,
  );

  @override
  String toString() => 'Quest($id, $title)';
}
