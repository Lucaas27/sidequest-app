import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../application/preferences_controller.dart';

/// Profile tab: identity header, recent spot, vibe defaults and preferences.
///
/// The identity, Recently viewed card and vibe pills are sample content.
/// Only the two preference rows react to taps.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.preferences,
    required this.onEditQuiz,
    super.key,
  });

  final PreferencesController preferences;
  final VoidCallback onEditQuiz;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.x6,
        AppSpacing.pageMargin,
        AppSpacing.x6,
      ),
      children: [
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: 64,
                child: Icon(
                  LucideIcons.user,
                  color: scheme.onSurfaceVariant,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Alex Rivera', style: text.headlineLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Mission District · San Francisco',
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '12 spots visited · 3 saved',
                    style: text.labelMedium?.copyWith(
                      color: scheme.secondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x6),
        Text('Recently viewed', style: text.titleLarge),
        const SizedBox(height: AppSpacing.x2),
        const _RecentlyViewedCard(),
        const SizedBox(height: AppSpacing.x6),
        Row(
          children: [
            Expanded(child: Text('Your vibe defaults', style: text.titleLarge)),
            InkWell(
              onTap: onEditQuiz,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.x2),
                  child: Center(
                    child: Text(
                      'Edit quiz',
                      style: text.labelLarge?.copyWith(color: scheme.primary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        Wrap(
          spacing: AppSpacing.x2,
          runSpacing: AppSpacing.x2,
          children: [
            _Pill(label: 'Creative', selected: true),
            _Pill(label: 'Outdoors', selected: true),
            _Pill(label: 'Under \$50'),
            _Pill(label: 'Within 3 mi'),
          ],
        ),
        const SizedBox(height: AppSpacing.x6),
        Text('Preferences', style: text.titleLarge),
        const SizedBox(height: AppSpacing.x2),
        ListenableBuilder(
          listenable: preferences,
          builder: (context, _) => Material(
            color: scheme.surfaceContainerLowest,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                _PreferenceRow(
                  icon: LucideIcons.mapPin,
                  iconColor: scheme.secondary,
                  title: 'Location services',
                  value: preferences.locationServices,
                  onText: 'Active',
                  onTextStyle: text.labelMedium?.copyWith(
                    color: scheme.secondary,
                  ),
                  onChanged: preferences.setLocationServices,
                ),
                Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
                _PreferenceRow(
                  icon: LucideIcons.bell,
                  iconColor: scheme.onSurfaceVariant,
                  title: 'Weekend event alerts',
                  value: preferences.weekendAlerts,
                  onText: 'On',
                  onTextStyle: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  onChanged: preferences.setWeekendAlerts,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentlyViewedCard extends StatelessWidget {
  const _RecentlyViewedCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x4),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: const SizedBox.square(dimension: 64),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Creative · \$42',
                    style: text.labelSmall?.copyWith(color: scheme.primary),
                  ),
                  const SizedBox(height: 2),
                  Text('Wheel-Throwing & Wine', style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Mission District · 0.6 mi',
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? scheme.secondaryContainer
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected ? scheme.onSecondaryContainer : scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onText,
    required this.onTextStyle,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final bool value;
  final String onText;
  final TextStyle? onTextStyle;
  final Future<void> Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = value ? onText : 'Off';
    void toggle() => onChanged(!value);
    return Semantics(
      button: true,
      toggled: value,
      label: title,
      value: status,
      onTap: toggle,
      excludeSemantics: true,
      child: InkWell(
        onTap: toggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Row(
              children: [
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: theme.textTheme.bodyLarge)),
                Text(
                  status,
                  style: value
                      ? onTextStyle
                      : theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
