import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';

/// Activity card from the Discovery Feed: image, category tag, favourite
/// button, then title, rating, meta line, price and status.
class ActivityCard extends StatelessWidget {
  const ActivityCard({
    required this.activity,
    required this.favourite,
    required this.onTap,
    required this.onToggleFavourite,
    super.key,
  });

  final Activity activity;
  final bool favourite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavourite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = activity.priceDollars.toStringAsFixed(
      activity.priceDollars % 1 == 0 ? 0 : 2,
    );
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
                  child: Image.asset(
                    activity.imageAsset,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: scheme.surfaceContainer,
                      child: Center(
                        child: Icon(
                          LucideIcons.image,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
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
                        activity.category,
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
                  child: _FavouriteButton(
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
                      const SizedBox(width: AppSpacing.x2),
                      Icon(LucideIcons.star, size: 16, color: scheme.primary),
                      const SizedBox(width: AppSpacing.x1),
                      Text(
                        activity.rating.toStringAsFixed(1),
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    '${activity.distanceMiles} mi · ${activity.neighbourhood}'
                    ' · Up to ${activity.groupSize}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    '\$$price / person',
                    style: AppTypography.mono.copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    activity.statusLine,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavouriteButton extends StatelessWidget {
  const _FavouriteButton({
    required this.title,
    required this.favourite,
    required this.onTap,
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
