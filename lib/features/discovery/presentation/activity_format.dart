import '../../activities/domain/activity.dart';

/// Price without trailing zeros: "42" or "12.50".
String formatPrice(Activity activity) => activity.priceDollars.toStringAsFixed(
  activity.priceDollars % 1 == 0 ? 0 : 2,
);

/// "2 hours" for whole hours, otherwise minutes ("90 min").
String formatDuration(Duration duration) {
  if (duration.inMinutes % 60 == 0) {
    final hours = duration.inHours;
    return hours == 1 ? '1 hour' : '$hours hours';
  }
  return '${duration.inMinutes} min';
}
