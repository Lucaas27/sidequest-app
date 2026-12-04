import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../activities/data/sample_activity_repository.dart';
import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_repository.dart';
import 'activity_card.dart';
import 'discovery_destinations.dart';
import 'feed_chip.dart';

class _Category {
  const _Category(this.label, this.icon, this.matches);

  final String label;
  final IconData icon;
  final bool Function(String category) matches;
}

final List<_Category> _categories = [
  _Category('All spots', LucideIcons.layoutGrid, (_) => true),
  _Category(
    'Creative',
    LucideIcons.palette,
    (c) => c == 'Craft' || c == 'Music',
  ),
  _Category('Outdoors', LucideIcons.mountain, (c) => c == 'Outdoors'),
  _Category(
    'Food and drink',
    LucideIcons.utensils,
    (c) => c == 'Food and drink',
  ),
];

/// Explore tab: search, category and summary chips, quiz prompt and the
/// activity cards from [ActivityRepository].
class DiscoveryFeed extends StatefulWidget {
  const DiscoveryFeed({
    this.repository = const SampleActivityRepository(),
    super.key,
  });

  final ActivityRepository repository;

  @override
  State<DiscoveryFeed> createState() => _DiscoveryFeedState();
}

class _DiscoveryFeedState extends State<DiscoveryFeed> {
  late final Future<List<Activity>> _activities = widget.repository
      .getActivities();
  int _category = 0;
  bool _within2Mi = false;
  bool _under45 = false;
  final Set<String> _favourites = {};

  List<Activity> _visible(List<Activity> all) => [
    for (final a in all)
      if (_categories[_category].matches(a.category) &&
          (!_within2Mi || a.distanceMiles <= 2) &&
          (!_under45 || a.priceDollars < 45))
        a,
  ];

  void _clearFilters() => setState(() {
    _category = 0;
    _within2Mi = false;
    _under45 = false;
  });

  void _toggleFavourite(String id) => setState(() {
    if (!_favourites.remove(id)) _favourites.add(id);
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FutureBuilder<List<Activity>>(
          future: _activities,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(key: Key('feedLoading')),
              );
            }
            return _buildFeed(context, snapshot.data ?? const []);
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: AppSpacing.pageMargin,
          child: Center(child: _MapPill(onTap: () => openMap(context))),
        ),
      ],
    );
  }

  Widget _buildFeed(BuildContext context, List<Activity> all) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visible = _visible(all);
    final count = visible.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        top: AppSpacing.x2,
        // Room for the Map pill below the last card.
        bottom: 44 + 2 * AppSpacing.pageMargin,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
            child: _SearchBar(),
          ),
          const SizedBox(height: AppSpacing.x4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: Row(
              children: [
                for (var i = 0; i < _categories.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.x2),
                  FeedChip(
                    key: Key('category-${_categories[i].label}'),
                    label: _categories[i].label,
                    icon: _categories[i].icon,
                    selected: i == _category,
                    fill: i == _category
                        ? scheme.onSurface
                        : scheme.surfaceContainer,
                    foreground: i == _category
                        ? scheme.surface
                        : scheme.onSurface,
                    onTap: () => setState(() => _category = i),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: Row(
              children: [
                _toggleChip(
                  context,
                  'Within 2 mi',
                  _within2Mi,
                  () => setState(() => _within2Mi = !_within2Mi),
                ),
                const SizedBox(width: AppSpacing.x2),
                _toggleChip(
                  context,
                  'Under \$45',
                  _under45,
                  () => setState(() => _under45 = !_under45),
                ),
                const SizedBox(width: AppSpacing.x4),
                Text(
                  count == 1 ? '1 spot' : '$count spots',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: _QuizCard(onTap: () => openMoodQuiz(context)),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          if (count == 0)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              child: _EmptyState(onClear: _clearFilters),
            )
          else
            for (final a in visible)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  0,
                  AppSpacing.pageMargin,
                  AppSpacing.cardGap,
                ),
                child: ActivityCard(
                  key: Key('card-${a.id}'),
                  activity: a,
                  favourite: _favourites.contains(a.id),
                  onTap: () => openActivityDetail(context, a),
                  onToggleFavourite: () => _toggleFavourite(a.id),
                ),
              ),
        ],
      ),
    );
  }

  Widget _toggleChip(
    BuildContext context,
    String label,
    bool on,
    VoidCallback onTap,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return FeedChip(
      key: Key('toggle-$label'),
      label: label,
      icon: on ? LucideIcons.check : null,
      selected: on,
      fill: on ? scheme.secondaryContainer : scheme.surfaceContainerLowest,
      foreground: scheme.onSurface,
      borderColor: on ? scheme.secondary : scheme.outlineVariant,
      onTap: onTap,
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.x4,
          right: AppSpacing.x1,
          top: AppSpacing.x1,
          bottom: AppSpacing.x1,
        ),
        child: Row(
          children: [
            Icon(LucideIcons.search, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.x2),
            Expanded(
              child: Text(
                'San Francisco · Under \$50 · Any mood',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Semantics(
              container: true,
              button: true,
              label: 'Filters',
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.slidersHorizontal,
                      size: 20,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Not sure what you feel like?',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Answer a few questions and we will match your mood.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.x4),
            Semantics(
              container: true,
              button: true,
              label: 'Take quiz',
              child: ExcludeSemantics(
                child: Material(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x4,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            'Take quiz',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.x6,
        // Keeps Clear filters clear of the floating Map pill.
        bottom: 44 + 2 * AppSpacing.pageMargin + AppSpacing.x6,
      ),
      child: Column(
        children: [
          Icon(LucideIcons.searchX, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'No spots match these filters',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.x4),
          FeedChip(
            label: 'Clear filters',
            fill: scheme.primary,
            foreground: scheme.onPrimary,
            onTap: onClear,
          ),
        ],
      ),
    );
  }
}

class _MapPill extends StatelessWidget {
  const _MapPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FeedChip(
      key: const Key('mapPill'),
      label: 'Map',
      icon: LucideIcons.map,
      fill: scheme.onSurface,
      foreground: scheme.surface,
      onTap: onTap,
    );
  }
}
