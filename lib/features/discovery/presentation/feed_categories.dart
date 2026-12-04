import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A category pill and the rule for which activity categories it shows.
class FeedCategory {
  const FeedCategory(this.label, this.icon, this.matches);

  final String label;
  final IconData icon;
  final bool Function(String category) matches;
}

bool _isAll(String category) => true;
bool _isCreative(String category) => category == 'Craft' || category == 'Music';
bool _isOutdoors(String category) => category == 'Outdoors';

const FeedCategory allSpots = FeedCategory(
  'All spots',
  LucideIcons.layoutGrid,
  _isAll,
);
const FeedCategory creative = FeedCategory(
  'Creative',
  LucideIcons.palette,
  _isCreative,
);
const FeedCategory outdoors = FeedCategory(
  'Outdoors',
  LucideIcons.mountain,
  _isOutdoors,
);

/// Category chips on Explore.
const List<FeedCategory> feedCategories = [
  allSpots,
  creative,
  outdoors,
  FeedCategory('Food and drink', LucideIcons.utensils, _isFoodAndDrink),
];

bool _isFoodAndDrink(String category) => category == 'Food and drink';
bool _isCozyNight(String category) =>
    category == 'Music' || category == 'Food and drink';

/// Category pills on the Map Explorer. There is no Cozy night category in the
/// data, so it matches Music or Food and drink.
const List<FeedCategory> mapCategories = [
  allSpots,
  creative,
  outdoors,
  FeedCategory('Cozy night', LucideIcons.moon, _isCozyNight),
];
