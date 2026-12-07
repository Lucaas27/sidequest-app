import '../../activities/domain/activity.dart';

const _symbols = {'USD': r'$', 'GBP': '£', 'EUR': '€'};

/// "$42" or "£12.50", with no trailing zeros.
String formatAmount(double value, String currency) {
  final number = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  final symbol = _symbols[currency];
  return symbol == null ? '$currency $number' : '$symbol$number';
}

/// "Free", "$42", "$42-$60" or "£12.50", or null when the price is unknown.
String? formatPrice(Activity activity) {
  final price = activity.price;
  if (price.isFree) return 'Free';
  final from = price.from;
  if (price.isUnknown || from == null) return null;
  final to = price.to;
  final low = formatAmount(from, price.currency);
  return to == null || to <= from
      ? low
      : '$low-${formatAmount(to, price.currency)}';
}

/// [formatPrice] with "/ person" on a paid price, or null when unknown.
String? formatPriceLine(Activity activity) {
  final label = formatPrice(activity);
  if (label == null || activity.price.isFree) return label;
  return '$label / person';
}

/// "2 hours" for whole hours, otherwise minutes ("90 min").
String formatDuration(Duration duration) {
  if (duration.inMinutes % 60 == 0) {
    final hours = duration.inHours;
    return hours == 1 ? '1 hour' : '$hours hours';
  }
  return '${duration.inMinutes} min';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Sat 12 Dec".
String formatDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}';
