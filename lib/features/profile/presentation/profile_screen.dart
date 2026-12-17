import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/market/market_format.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../activities/domain/activity.dart';
import '../../discovery/application/filter_controller.dart';
import '../../discovery/application/saved_controller.dart';
import '../../discovery/presentation/activity_format.dart';
import '../../discovery/presentation/host_site_launcher.dart';
import '../application/delete_my_data.dart';
import '../application/preferences_controller.dart';
import '../application/recently_viewed_controller.dart';
import '../application/vibe_defaults_controller.dart';
import 'account_section.dart';
import 'delete_data_section.dart';
import 'feedback_row.dart';
import 'privacy_policy_row.dart';

/// Profile tab: identity, recently viewed spots, vibe defaults and
/// preferences, all from data stored on the device.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.preferences,
    required this.saved,
    required this.recent,
    required this.defaults,
    required this.onOpenActivity,
    required this.onEditDefaults,
    required this.onDeleteData,
    this.authService = const DisabledAuthService(),
    this.privacyPolicyUri,
    this.feedbackUri,
    this.linkLauncher = const UrlLauncherHostSiteLauncher(),
    super.key,
  });

  final PreferencesController preferences;
  final SavedController saved;
  final RecentlyViewedController recent;
  final VibeDefaultsController defaults;
  final void Function(Activity activity) onOpenActivity;
  final VoidCallback onEditDefaults;
  final DeleteMyData onDeleteData;
  final AuthService authService;
  final Uri? privacyPolicyUri;
  final Uri? feedbackUri;
  final HostSiteLauncher linkLauncher;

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
                  Text('Guest', style: text.headlineLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Your spots stay on this device',
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ListenableBuilder(
                    listenable: Listenable.merge([saved, recent]),
                    builder: (context, _) => Text(
                      '${recent.items.length} viewed · '
                      '${saved.saved.length} saved',
                      style: text.labelMedium?.copyWith(
                        color: scheme.secondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x6),
        AccountSection(authService: authService),
        DeleteDataSection(authService: authService, onDelete: onDeleteData),
        if (feedbackUri case final uri?)
          FeedbackRow(uri: uri, launcher: linkLauncher),
        if (privacyPolicyUri case final uri?)
          PrivacyPolicyRow(uri: uri, launcher: linkLauncher),
        const SizedBox(height: AppSpacing.x6),
        Text('Recently viewed', style: text.titleLarge),
        const SizedBox(height: AppSpacing.x2),
        ListenableBuilder(
          listenable: recent,
          builder: (context, _) {
            final items = recent.items;
            if (items.isEmpty) {
              return _EmptyNote(
                'Spots you open show up here.',
                color: scheme.onSurfaceVariant,
              );
            }
            return Column(
              children: [
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.x2),
                    child: _RecentlyViewedCard(
                      key: Key('recent-${a.id}'),
                      activity: a,
                      onTap: () => onOpenActivity(a),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.x6),
        Row(
          children: [
            Expanded(child: Text('Your vibe defaults', style: text.titleLarge)),
            InkWell(
              onTap: onEditDefaults,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.x2),
                  child: Center(
                    child: Text(
                      'Edit',
                      style: text.labelLarge?.copyWith(color: scheme.primary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        ListenableBuilder(
          listenable: defaults,
          builder: (context, _) {
            final pills = _defaultPills(defaults.state);
            if (pills.isEmpty) {
              return _EmptyNote(
                'No defaults yet. Tap Edit to pick moods, budget and '
                'distance.',
                color: scheme.onSurfaceVariant,
              );
            }
            return Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (final (label, mood) in pills)
                  _Pill(label: label, selected: mood),
              ],
            );
          },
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
                // Weekend event alerts return with push under #98.
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x6),
        Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.info, size: 20, color: scheme.secondary),
                const SizedBox(width: AppSpacing.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('About links', style: text.titleMedium),
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        'Some links to Viator and event tickets may earn Sidequest a commission when you book. This does not change the price you pay.',
                        style: text.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The pills for the defaults that differ from "no limit", as (label,
/// isMood).
List<(String, bool)> _defaultPills(FilterState f) => [
  for (final m in FilterOptions.moods)
    if (f.moods.contains(m)) (m, true),
  if (f.maxPrice < FilterOptions.defaultPrice)
    (budgetLabel(f.maxPrice, currency: f.currency), false),
  if (f.maxDistance < FilterOptions.defaultDistance)
    ('Within ${formatDistanceValue(f.maxDistance.roundToDouble())}', false),
];

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message, {required this.color});

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
    ),
  );
}

class _RecentlyViewedCard extends StatelessWidget {
  const _RecentlyViewedCard({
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
    final text = theme.textTheme;
    final price = formatPrice(activity);
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [categoryLabel(activity), ?price].join(' · '),
                        style: text.labelSmall?.copyWith(color: scheme.primary),
                      ),
                      const SizedBox(height: 2),
                      Text(activity.title, style: text.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        cardMetaLine(context, activity, DateTime.now()),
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
