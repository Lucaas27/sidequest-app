import 'package:flutter/foundation.dart';

import '../../../core/market/market.dart';
import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_query.dart';

/// Filter options offered by the Filters sheet, in display order.
abstract final class FilterOptions {
  static const List<String> neighbourhoods = [
    'Shoreditch',
    'Soho',
    'Covent Garden',
    'South Bank',
  ];
  static const List<String> moods = [
    'Creative',
    'Outdoors',
    'Cozy night',
    'Food & coffee',
    'Solo friendly',
  ];
  static const List<String> whens = ['Tonight', 'Tomorrow', 'This weekend'];

  /// The launch market's "no limit" values, in its units.
  static const double defaultDistance = launchMaxDistance;
  static const double defaultPrice = launchMaxPrice;

  /// Activity categories each mood stands for. "Cozy night" and "Solo
  /// friendly" are stored and shown in the summary but never change the
  /// result. The same goes for every "When" option.
  static const Map<String, Set<String>> moodCategories = activityMoodCategories;
}

/// The filters applied to the Discovery feed. Defaults mean "no limit".
/// [maxDistance] is in the launch market's distance unit and [maxPrice] is in
/// [currency].
@immutable
class FilterState {
  const FilterState({
    this.maxDistance = FilterOptions.defaultDistance,
    this.maxPrice = FilterOptions.defaultPrice,
    this.currency = launchCurrency,
    this.moods = const {},
    this.when,
    this.neighbourhoods = const {},
  });

  final double maxDistance;
  final double maxPrice;
  final String currency;
  final Set<String> moods;
  final String? when;
  final Set<String> neighbourhoods;

  bool get isDefault => this == const FilterState();

  FilterState copyWith({
    double? maxDistance,
    double? maxPrice,
    Set<String>? moods,
    String? Function()? when,
    Set<String>? neighbourhoods,
  }) => FilterState(
    maxDistance: maxDistance ?? this.maxDistance,
    maxPrice: maxPrice ?? this.maxPrice,
    currency: currency,
    moods: moods ?? this.moods,
    when: when != null ? when() : this.when,
    neighbourhoods: neighbourhoods ?? this.neighbourhoods,
  );

  /// Dimensions are AND-ed; values inside moods and neighbourhoods are OR-ed.
  bool matches(Activity a) {
    final categories = {
      for (final m in moods) ...?FilterOptions.moodCategories[m],
    };
    return a.distanceKm <= launchMarket.toKilometres(maxDistance) &&
        a.price.withinBudget(maxPrice, currency) &&
        (categories.isEmpty || categories.contains(a.category)) &&
        (neighbourhoods.isEmpty || neighbourhoods.contains(a.neighbourhood));
  }

  /// The same filters as an [ActivityQuery]. "When" is left out, as it
  /// changes nothing today.
  ActivityQuery toQuery() => ActivityQuery(
    radiusKm: launchMarket.toKilometres(maxDistance),
    maxPrice: maxPrice,
    currency: currency,
    moods: moods,
    neighbourhoods: neighbourhoods,
  );

  @override
  bool operator ==(Object other) =>
      other is FilterState &&
      other.maxDistance == maxDistance &&
      other.maxPrice == maxPrice &&
      other.currency == currency &&
      other.when == when &&
      setEquals(other.moods, moods) &&
      setEquals(other.neighbourhoods, neighbourhoods);

  @override
  int get hashCode => Object.hash(
    maxDistance,
    maxPrice,
    currency,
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
