import 'dart:math' as math;

import '../../activities/domain/activity.dart';

/// Width to height of the featured photo on screen.
const double featuredAspectRatio = 16 / 10;

/// The photo may be at most this much wider or narrower (as width / height)
/// than the frame, so the crop does not cut away most of it.
const double _minSourceRatio = 1.2;
const double _maxSourceRatio = 2.2;

/// Whether [image] has enough pixels to look sharp in a frame of
/// [frameWidth] x [frameHeight] logical pixels. Beyond 2x more pixels show no
/// difference on a phone, so [pixelRatio] counts at most 2.
bool isSharpEnough(
  FeaturedImage image, {
  required double frameWidth,
  required double frameHeight,
  required double pixelRatio,
}) {
  final scale = math.min(pixelRatio, 2.0);
  final ratio = image.width / image.height;
  return image.width >= frameWidth * scale &&
      image.height >= frameHeight * scale &&
      ratio >= _minSourceRatio &&
      ratio <= _maxSourceRatio;
}

/// The event to show with a large photo: only the first event of the feed,
/// and only when its photo is sharp enough for the frame and is not in [skip]
/// (ids whose photo failed). Null otherwise, so the feed stays a plain compact
/// list in its own order. Later events are never moved up.
Activity? pickFeatured(
  List<Activity> items, {
  required double frameWidth,
  required double pixelRatio,
  Set<String> skip = const {},
}) {
  if (items.isEmpty) return null;
  final first = items.first;
  final image = first.featuredImage;
  if (image == null || skip.contains(first.id)) return null;
  final frameHeight = frameWidth / featuredAspectRatio;
  return isSharpEnough(
        image,
        frameWidth: frameWidth,
        frameHeight: frameHeight,
        pixelRatio: pixelRatio,
      )
      ? first
      : null;
}
