import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';
import 'activity_format.dart';
import 'activity_image.dart';

/// Activity card from the Discovery Feed: image, category tag, favourite
/// button, then title, rating, meta line, price and status.
class ActivityCard extends StatelessWidget {
  const ActivityCard({
    required this.activity,
    required this.favourite,
    required this.onTap,
    required this.onToggleFavourite,
    this.now,
    this.photoUrl,
    this.onPhotoFailed,
    super.key,
  });

  final Activity activity;
  final bool favourite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavourite;

  /// The moment used to tell if a place is open. Defaults to now.
  final DateTime? now;

  /// A photo to draw instead of [Activity.imageUrl], and what to do when it
  /// fails to load. The Discover feed uses these for its one large photo.
  final String? photoUrl;
  final VoidCallback? onPhotoFailed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = formatPriceLine(activity);
    final status = activity.statusLine;
    final credit = (photoUrl ?? activity.imageUrl) == null
        ? null
        : activity.imageCredit;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: ActivityImage(
                    activity: activity,
                    photoUrl: photoUrl,
                    onFailed: onPhotoFailed,
                  ),
                ),
                if (credit != null)
                  Positioned(
                    bottom: AppSpacing.x1,
                    left: AppSpacing.x2,
                    child: Text(
                      'Photo: $credit',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.surfaceContainerLowest,
                        shadows: const [Shadow(blurRadius: 4)],
                      ),
                    ),
                  ),
                Positioned(
                  top: AppSpacing.x4,
                  left: AppSpacing.x4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x2 + AppSpacing.x1,
                        vertical: AppSpacing.x1,
                      ),
                      child: Text(
                        categoryLabel(activity),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.x2,
                  right: AppSpacing.x2,
                  child: FavouriteButton(
                    title: activity.title,
                    favourite: favourite,
                    onTap: onToggleFavourite,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          activity.title,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      if (activity.rating != null)
                        const SizedBox(width: AppSpacing.x2),
                      if (activity.rating != null)
                        Icon(LucideIcons.star, size: 16, color: scheme.primary),
                      if (activity.rating != null)
                        const SizedBox(width: AppSpacing.x1),
                      if (activity.rating != null)
                        Text(
                          activity.rating!.toStringAsFixed(1),
                          style: theme.textTheme.labelLarge,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    cardMetaLine(context, activity, now ?? DateTime.now()),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (price != null) ...[
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      price,
                      style: AppTypography.mono.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                  if (status != null) ...[
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      status,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The round save button, 44 px square for a comfortable tap.
class FavouriteButton extends StatelessWidget {
  const FavouriteButton({
    required this.title,
    required this.favourite,
    required this.onTap,
    super.key,
  });

  final String title;
  final bool favourite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      toggled: favourite,
      label: favourite ? 'Remove $title from saved' : 'Save $title',
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              // Lucide has no filled glyph, so the saved state fills the
              // circle with the primary colour instead.
              child: DecoratedBox(
                key: const Key('favouriteCircle'),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: favourite
                      ? scheme.primary
                      : scheme.surfaceContainerLowest,
                ),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    LucideIcons.heart,
                    size: 20,
                    color: favourite ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
