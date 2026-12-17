import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';
import 'activity_card.dart';
import 'activity_format.dart';
import 'activity_image.dart';

/// Side of the square thumbnail, in logical pixels.
const double compactThumbnailSize = 88;

/// A Discover row: small photo on the left, then title, date and place, and
/// price. The save button sits at the top right.
class CompactActivityCard extends StatelessWidget {
  const CompactActivityCard({
    required this.activity,
    required this.favourite,
    required this.onTap,
    required this.onToggleFavourite,
    this.now,
    super.key,
  });

  final Activity activity;
  final bool favourite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavourite;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = formatPriceLine(activity);
    final status = activity.statusLine;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x2 + AppSpacing.x1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    key: const Key('compactThumbnail'),
                    width: compactThumbnailSize,
                    height: compactThumbnailSize,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.standard),
                      child: ActivityImage(
                        activity: activity,
                        photoUrl: activity.thumbnailUrl,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x4 - AppSpacing.x1),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: compactThumbnailSize,
                      ),
                      child: Padding(
                        // Room for the save button at the top right.
                        padding: const EdgeInsets.only(right: 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.x1),
                            Text(
                              cardMetaLine(
                                context,
                                activity,
                                now ?? DateTime.now(),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (price != null || activity.rating != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.x1,
                                ),
                                child: Row(
                                  children: [
                                    if (price != null)
                                      Flexible(
                                        child: Text(
                                          price,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.mono.copyWith(
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    if (activity.rating != null) ...[
                                      const SizedBox(width: AppSpacing.x2),
                                      Icon(
                                        LucideIcons.star,
                                        size: 14,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.x1),
                                      Text(
                                        activity.rating!.toStringAsFixed(1),
                                        style: theme.textTheme.labelMedium,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            if (status != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.x1,
                                ),
                                child: Text(
                                  status,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.secondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: FavouriteButton(
                title: activity.title,
                favourite: favourite,
                onTap: onToggleFavourite,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
