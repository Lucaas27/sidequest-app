/// Value types used by [Quest]. Pure Dart, no Flutter imports.
library;

/// Quest categories from PRODUCT.md.
enum QuestCategory {
  anywhere('anywhere'),
  explore('explore');

  const QuestCategory(this.wireValue);

  /// The value stored in the bundled dataset.
  final String wireValue;

  static QuestCategory fromWireValue(String value) => QuestCategory.values
      .firstWhere(
        (category) => category.wireValue == value,
        orElse: () => throw FormatException('Unknown quest category: $value'),
      );
}

/// Cost tiers from PRODUCT.md.
enum CostTier {
  free('free'),
  low('low'),
  medium('medium');

  const CostTier(this.wireValue);

  /// The value stored in the bundled dataset.
  final String wireValue;

  static CostTier fromWireValue(String value) => CostTier.values.firstWhere(
    (tier) => tier.wireValue == value,
    orElse: () => throw FormatException('Unknown cost tier: $value'),
  );
}

/// The fixed mood vocabulary from PRODUCT.md. No other tags are allowed.
enum MoodTag {
  chilled('chilled'),
  playful('playful'),
  adventurous('adventurous'),
  romantic('romantic'),
  curious('curious'),
  creative('creative'),
  energetic('energetic');

  const MoodTag(this.wireValue);

  /// The value stored in the bundled dataset.
  final String wireValue;

  static MoodTag fromWireValue(String value) => MoodTag.values.firstWhere(
    (tag) => tag.wireValue == value,
    orElse: () => throw FormatException('Unknown mood tag: $value'),
  );
}

/// An inclusive duration range in minutes.
class DurationRange {
  const DurationRange({required this.minMinutes, required this.maxMinutes});

  factory DurationRange.fromJson(Map<String, dynamic> json) {
    return DurationRange(
      minMinutes: json['min'] as int,
      maxMinutes: json['max'] as int,
    );
  }

  final int minMinutes;
  final int maxMinutes;

  Map<String, dynamic> toJson() => {'min': minMinutes, 'max': maxMinutes};

  @override
  bool operator ==(Object other) =>
      other is DurationRange &&
      other.minMinutes == minMinutes &&
      other.maxMinutes == maxMinutes;

  @override
  int get hashCode => Object.hash(minMinutes, maxMinutes);

  @override
  String toString() => 'DurationRange($minMinutes–$maxMinutes min)';
}
