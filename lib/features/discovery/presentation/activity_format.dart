import 'package:material_ui/material_ui.dart';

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

/// The date in the device locale, for example "Sat, Dec 14" in English.
String formatDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date.toLocal());

/// The time of day in the device locale and time zone, for example "8:00 PM".
String formatTime(BuildContext context, DateTime date) {
  final local = date.toLocal();
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: local.hour, minute: local.minute),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

/// [formatDate] and [formatTime] together, for example "Sat, Dec 14 · 8:00 PM".
String formatDateTime(BuildContext context, DateTime date) =>
    '${formatDate(context, date)} · ${formatTime(context, date)}';

String _minutesToTime(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// "Open until 10 PM" or "Closed now", or null when the hours are unknown.
String? formatOpenStatus(BuildContext context, Activity a, DateTime now) {
  final hours = a.openingHours;
  if (hours == null) return null;
  final status = hours.statusAt(now);
  return status.isOpen
      ? 'Open until ${_minutesToTime(context, status.closesAtMinutes!)}'
      : 'Closed now';
}

/// "9:00 AM - 5:00 PM" for each period on [weekday], or "Closed".
String formatDayHours(BuildContext context, OpeningHours hours, int weekday) {
  final today = [
    for (final p in hours.periods)
      if (p.weekday == weekday) p,
  ]..sort((a, b) => a.opensAtMinutes.compareTo(b.opensAtMinutes));
  if (today.isEmpty) return 'Closed';
  return today
      .map(
        (p) =>
            '${_minutesToTime(context, p.opensAtMinutes)} - '
            '${_minutesToTime(context, p.closesAtMinutes)}',
      )
      .join(', ');
}

/// The category, or the kind ("Event", "Place", "Experience") when the
/// provider gave none.
String categoryLabel(Activity a) {
  if (a.category.trim().isNotEmpty) return a.category;
  return switch (a.kind) {
    ActivityKind.experience => 'Experience',
    ActivityKind.event => 'Event',
    ActivityKind.place => 'Place',
  };
}

/// The line under the title on a card, by kind. Facts that are not known are
/// left out.
String cardMetaLine(BuildContext context, Activity a, DateTime now) {
  final parts = <String>[];
  switch (a.kind) {
    case ActivityKind.experience:
      parts.add('${a.distanceMiles} mi');
      parts.add(a.neighbourhood);
      if (a.duration != null) parts.add(formatDuration(a.duration!));
      if (a.groupSize != null) parts.add('Up to ${a.groupSize}');
    case ActivityKind.event:
      if (a.startsAt != null) parts.add(formatDateTime(context, a.startsAt!));
      parts.add(a.venue ?? a.neighbourhood);
    case ActivityKind.place:
      final open = formatOpenStatus(context, a, now);
      if (open != null) parts.add(open);
      parts.add('${a.distanceMiles} mi');
      parts.add(a.neighbourhood);
  }
  return parts.join(' · ');
}
