import 'package:flutter/foundation.dart';

import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_query.dart';

/// Filter options offered by the Filters sheet, in display order.
abstract final class FilterOptions {
  static const List<String> neighbourhoods = [
    'Mission District',
    'Hayes Valley',
    'Crissy Field',
    'Ferry Building',
  ];
  static const List<String> moods = [
    'Creative',
    'Outdoors',
    'Cozy night',
    'Food & coffee',
    'Solo friendly',
  ];
  static const List<String> whens = ['Tonight', 'Tomorrow', 'This weekend'];

  static const double defaultDistance = 15;
  static const double defaultPrice = 120;

  /// Activity categories each mood stands for. "Cozy night" and "Solo
  /// friendly" are stored and shown in the summary but never change the
  /// result. The same goes for every "When" option.
  static const Map<String, Set<String>> moodCategories = activityMoodCategories;
}

/// The filters applied to the Discovery feed. Defaults mean "no limit".
@immutable
class FilterState {
  const FilterState({
    this.maxDistanceMiles = FilterOptions.defaultDistance,
    this.maxPriceDollars = FilterOptions.defaultPrice,
    this.moods = const {},
    this.when,
    this.neighbourhoods = const {},
  });

  final double maxDistanceMiles;
  final double maxPriceDollars;
  final Set<String> moods;
  final String? when;
  final Set<String> neighbourhoods;

  bool get isDefault => this == const FilterState();

  FilterState copyWith({
    double? maxDistanceMiles,
    double? maxPriceDollars,
    Set<String>? moods,
    String? Function()? when,
    Set<String>? neighbourhoods,
  }) => FilterState(
    maxDistanceMiles: maxDistanceMiles ?? this.maxDistanceMiles,
    maxPriceDollars: maxPriceDollars ?? this.maxPriceDollars,
    moods: moods ?? this.moods,
    when: when != null ? when() : this.when,
    neighbourhoods: neighbourhoods ?? this.neighbourhoods,
  );

  /// Dimensions are AND-ed; values inside moods and neighbourhoods are OR-ed.
  bool matches(Activity a) {
    final categories = {
      for (final m in moods) ...?FilterOptions.moodCategories[m],
    };
    return a.distanceMiles <= maxDistanceMiles &&
        a.price.withinBudget(maxPriceDollars) &&
        (categories.isEmpty || categories.contains(a.category)) &&
        (neighbourhoods.isEmpty || neighbourhoods.contains(a.neighbourhood));
  }

  /// The same filters as an [ActivityQuery]. "When" is left out, as it
  /// changes nothing today.
  ActivityQuery toQuery() => ActivityQuery(
    radiusMiles: maxDistanceMiles,
    maxPrice: maxPriceDollars,
    moods: moods,
    neighbourhoods: neighbourhoods,
  );

  @override
  bool operator ==(Object other) =>
      other is FilterState &&
      other.maxDistanceMiles == maxDistanceMiles &&
      other.maxPriceDollars == maxPriceDollars &&
      other.when == when &&
      setEquals(other.moods, moods) &&
      setEquals(other.neighbourhoods, neighbourhoods);

  @override
  int get hashCode => Object.hash(
    maxDistanceMiles,
    maxPriceDollars,
    when,
    Object.hashAllUnordered(moods),
    Object.hashAllUnordered(neighbourhoods),
  );
}

/// Holds the applied [FilterState] and notifies the feed when it changes.
class FilterController extends ChangeNotifier {
  FilterState _state = const FilterState();

  FilterState get state => _state;

  void apply(FilterState next) {
    if (next == _state) return;
    _state = next;
    notifyListeners();
  }

  void reset() => apply(const FilterState());
}
