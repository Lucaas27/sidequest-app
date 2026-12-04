import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';
import 'activity_format.dart';

/// Display-only stand-in for the user's position, at a fixed spot on the map.
/// It is not derived from any device data.
class UserDot extends StatelessWidget {
  const UserDot({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: DecoratedBox(
          key: const Key('userDot'),
          decoration: BoxDecoration(
            color: scheme.secondary,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.surfaceContainerLowest, width: 2),
          ),
          child: const SizedBox(width: 16, height: 16),
        ),
      ),
    );
  }
}

/// Display-only "Center on my location" button. It requests no permission
/// and reads no location, so tapping it does nothing.
class MyLocationButton extends StatelessWidget {
  const MyLocationButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: 'Center on my location',
      child: ExcludeSemantics(
        child: InkResponse(
          key: const Key('myLocationButton'),
          onTap: () {},
          radius: 22,
          child: SizedBox(
            width: 44,
            height: 44,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Icon(
                LucideIcons.locateFixed,
                size: 20,
                color: scheme.secondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MapEmptyMessage extends StatelessWidget {
  const MapEmptyMessage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.x4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.mapPinOff,
                size: 32,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                'No spots to show here',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                'Try another pill, or head back to change your filters.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom card for the selected spot. Tapping it opens the detail screen.
class SelectedSpotCard extends StatelessWidget {
  const SelectedSpotCard({
    required this.activity,
    required this.onTap,
    super.key,
  });

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final free = activity.priceDollars == 0;
    return Semantics(
      container: true,
      button: true,
      label: 'View ${activity.title}',
      child: ExcludeSemantics(
        child: Material(
          color: scheme.surfaceContainerLowest,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: SizedBox(
                      width: 96,
                      height: 96,
                      child: Icon(
                        LucideIcons.mapPin,
                        size: 32,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${activity.category} · ${activity.statusLine}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x1),
                            Icon(
                              LucideIcons.star,
                              size: 12,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              activity.rating.toStringAsFixed(1),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x1),
                        Text(
                          activity.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '${activity.neighbourhood} · '
                          '${activity.distanceMiles} mi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x1),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                free
                                    ? 'Free'
                                    : '\$${formatPrice(activity)} / person',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.mono.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            Text(
                              'View spot',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.secondary,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              LucideIcons.arrowRight,
                              size: 14,
                              color: scheme.secondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
