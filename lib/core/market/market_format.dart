import 'market.dart';

/// "£25" or "£12.50". A currency with no symbol shows its code, as in
/// "CHF 12". Whole amounts have no decimals. [currency] defaults to the
/// launch market's.
String formatMoney(double amount, {String? currency}) {
  final code = currency ?? launchMarket.currency;
  final number = amount % 1 == 0
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
  final symbol = currencySymbols[code];
  return symbol == null ? '$code $number' : '$symbol$number';
}

/// The budget as a cap, for example "Under £25", or "Free only" for 0.
String budgetLabel(double maxPrice, {String? currency}) => maxPrice == 0
    ? 'Free only'
    : 'Under ${formatMoney(maxPrice.roundToDouble(), currency: currency)}';

/// One decimal at most, without a trailing ".0": "1.9", "25".
String _number(double value) {
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

/// A distance in kilometres, shown in the market's unit: "1.9 km".
String formatDistance(double km, {Market market = launchMarket}) =>
    formatDistanceValue(market.fromKilometres(km), market: market);

/// A distance already in the market's unit, such as a filter value: "25 km".
String formatDistanceValue(double value, {Market market = launchMarket}) =>
    '${_number(value)} ${market.distanceUnit.label}';

/// The same distance for a screen reader: "25 kilometres".
String spokenDistanceValue(double value, {Market market = launchMarket}) =>
    '${_number(value)} ${market.distanceUnit.spoken}';
