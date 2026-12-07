/// The launch market: the currency, distance units and the price and distance
/// choices the app offers. This is the only place with currency symbols and
/// unit labels. Decision: the UK launch (GBP, kilometres, Europe/London), from
/// #83. The search location comes from the device (#92); [Market.city] is only
/// the fallback before a city is chosen.
library;

/// Units a distance can be shown in.
enum DistanceUnit {
  kilometres(label: 'km', spoken: 'kilometres', kmPerUnit: 1),
  miles(label: 'mi', spoken: 'miles', kmPerUnit: 1.609344);

  const DistanceUnit({
    required this.label,
    required this.spoken,
    required this.kmPerUnit,
  });

  /// Short form on screen, for example "km".
  final String label;

  /// Word for screen readers, for example "kilometres".
  final String spoken;

  /// Kilometres in one unit.
  final double kmPerUnit;
}

/// One choice on the price row of the Filters sheet: [label] sets the budget
/// to [max] (0 means free only).
class PricePreset {
  const PricePreset(this.label, this.max);

  final String label;
  final double max;
}

/// Settings for one market. Prices are in [currency] and distances in
/// [distanceUnit]. Filter values are stored in these units.
class Market {
  const Market({
    required this.city,
    required this.currency,
    required this.distanceUnit,
    required this.minDistance,
    required this.maxDistance,
    required this.distanceDivisions,
    required this.maxPrice,
    required this.priceDivisions,
    required this.pricePresets,
  });

  /// The fallback city for the search, shown before the device location.
  final String city;

  /// ISO 4217 code, for example "GBP".
  final String currency;
  final DistanceUnit distanceUnit;

  /// Slider range for the distance limit. [maxDistance] is also "no limit".
  final double minDistance;
  final double maxDistance;
  final int distanceDivisions;

  /// Slider top for the price limit. It is also "no limit".
  final double maxPrice;
  final int priceDivisions;
  final List<PricePreset> pricePresets;

  /// Converts kilometres to the market's unit.
  double fromKilometres(double km) => km / distanceUnit.kmPerUnit;

  /// Converts a value in the market's unit to kilometres.
  double toKilometres(double value) => value * distanceUnit.kmPerUnit;
}

/// Currency symbols for the codes the app shows with a symbol. Other codes
/// show the code itself.
const Map<String, String> currencySymbols = {
  'GBP': '£',
  'EUR': '€',
  'USD': r'$',
};

/// Launch market values that defaults need in constant expressions. They
/// feed [launchMarket] below and must match it.
const String launchCurrency = 'GBP';
const double launchMaxDistance = 25;
const double launchMaxPrice = 120;

const Market launchMarket = Market(
  city: 'London',
  currency: launchCurrency,
  distanceUnit: DistanceUnit.kilometres,
  minDistance: 1,
  maxDistance: launchMaxDistance,
  distanceDivisions: 24,
  maxPrice: launchMaxPrice,
  priceDivisions: 24,
  pricePresets: [
    PricePreset('Free', 0),
    PricePreset('£', 25),
    PricePreset('££', 50),
    PricePreset('£££', 100),
  ],
);
