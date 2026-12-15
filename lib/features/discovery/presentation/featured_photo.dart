import 'dart:math' as math;

import '../../activities/domain/activity.dart';

/// How far down the list the featured event may come from. A photo further
/// down is not worth moving up past events the person would see first.
const int featuredLookahead = 8;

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

/// The one event to show with a large photo: the first of the first
/// [featuredLookahead] events whose photo is sharp enough for the frame and
/// that is not in [skip] (ids whose photo failed). Null when none is, so the
/// feed stays a plain compact list. The list order is never changed here.
Activity? pickFeatured(
  List<Activity> items, {
  required double frameWidth,
  required double pixelRatio,
  Set<String> skip = const {},
}) {
  final frameHeight = frameWidth / featuredAspectRatio;
  for (final a in items.take(featuredLookahead)) {
    final image = a.featuredImage;
    if (image == null || skip.contains(a.id)) continue;
    if (isSharpEnough(
      image,
      frameWidth: frameWidth,
      frameHeight: frameHeight,
      pixelRatio: pixelRatio,
    )) {
      return a;
    }
  }
  return null;
}
