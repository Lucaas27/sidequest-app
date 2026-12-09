import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../activities/data/sample_activity_repository.dart';
import '../../activities/data/api_activity_repository.dart';
import '../../../core/market/market.dart';
import '../../../core/market/market_format.dart';
import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_query.dart';
import '../../activities/domain/activity_repository.dart';
import '../application/filter_controller.dart';
import '../application/saved_controller.dart';
import 'activity_card.dart';
import 'discovery_destinations.dart';
import 'feed_chip.dart';
import '../../profile/application/recently_viewed_controller.dart';
import 'filters_sheet.dart';
import '../../location/location_controller.dart';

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
    this.filters,
    this.saved,
    this.recent,
    this.location,
    this.onChooseCity,
    super.key,
  });

  final ActivityRepository repository;

  /// Shared applied filters. The feed owns its own when none is given.
  final FilterController? filters;

  /// Shared saved activities. The feed owns its own when none is given.
  final SavedController? saved;

  /// Records the activities opened from the feed.
  final RecentlyViewedController? recent;
  final LocationController? location;
  final VoidCallback? onChooseCity;

  @override
  State<DiscoveryFeed> createState() => _DiscoveryFeedState();
}

class _DiscoveryFeedState extends State<DiscoveryFeed> {
  String? _areaName;
  bool _locationLoaded = false;
  late Future<List<Activity>> _activities = widget.location == null
      ? widget.repository.getActivities()
      : _loadAtLocation();

  Future<List<Activity>> _loadAtLocation() async {
    final location = widget.location!;
    await location.ready;
    final results = await widget.repository.search(
      ActivityQuery(location: location.point),
    );
    if (widget.repository is ApiActivityRepository &&
        location.devicePoint != null) {
      final area = await (widget.repository as ApiActivityRepository)
          .reversePlace(location.point);
      if (mounted && area != _areaName) setState(() => _areaName = area);
    }
    if (widget.repository is SampleActivityRepository ||
        widget.repository is ApiActivityRepository) {
      return [
        for (final activity in results) activity.fromPoint(location.point),
      ];
    }
    return results;
  }

  @override
  void initState() {
    super.initState();
    widget.location?.addListener(_locationChanged);
  }

  void _locationChanged() {
    if (!_locationLoaded) {
      _locationLoaded = true;
      return;
    }
    if (mounted) {
      setState(() {
        _activities = _loadAtLocation();
      });
    }
  }

  void _retry() => setState(() => _activities = _loadAtLocation());
  int _category = 0;
  FilterController? _ownFilters;
  SavedController? _ownSaved;

  FilterController get _filters =>
      widget.filters ?? (_ownFilters ??= FilterController());

  SavedController get _saved =>
      widget.saved ?? (_ownSaved ??= SavedController());

  @override
  void dispose() {
    _ownFilters?.dispose();
    _ownSaved?.dispose();
    widget.location?.removeListener(_locationChanged);
    super.dispose();
  }

  List<Activity> _visible(List<Activity> all, FilterState filters) => [
    for (final a in all)
      if (_categories[_category].matches(a.category) && filters.matches(a)) a,
  ];

  void _clearFilters() {
    setState(() => _category = 0);
    _filters.reset();
  }

  void _openFilters(List<Activity> all) => showFiltersSheet(
    context,
    controller: _filters,
    countFor: (draft) => _visible(all, draft).length,
  );

  /// One summary chip per active dimension: label and the state without it.
  List<(String, FilterState)> _summary(FilterState f) => [
    if (f.maxDistance < FilterOptions.defaultDistance)
      (
        'Within ${formatDistanceValue(f.maxDistance.roundToDouble())}',
        f.copyWith(maxDistance: FilterOptions.defaultDistance),
      ),
    if (f.maxPrice < FilterOptions.defaultPrice)
      (_budget(f), f.copyWith(maxPrice: FilterOptions.defaultPrice)),
    for (final m in FilterOptions.moods)
      if (f.moods.contains(m)) (m, f.copyWith(moods: {...f.moods}..remove(m))),
    for (final n in FilterOptions.neighbourhoods)
      if (f.neighbourhoods.contains(n))
        (n, f.copyWith(neighbourhoods: {...f.neighbourhoods}..remove(n))),
    if (f.when != null) (f.when!, f.copyWith(when: () => null)),
  ];

  String _budget(FilterState f) =>
      budgetLabel(f.maxPrice, currency: f.currency);

  String _searchText(FilterState f) {
    // Unfiltered text keeps a "Under £50" budget although the price limit is
    // open.
    final budget = f.maxPrice < FilterOptions.defaultPrice
        ? _budget(f)
        : budgetLabel(50, currency: f.currency);
    final moods = [
      for (final m in FilterOptions.moods)
        if (f.moods.contains(m)) m,
    ];
    final city = widget.location?.city ?? launchMarket.city;
    return '${widget.location?.devicePoint == null ? city : (_areaName ?? 'Near you')} · $budget · '
        '${moods.isEmpty ? 'Any mood' : moods.join(', ')}';
  }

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
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load activities'),
                    TextButton(onPressed: _retry, child: const Text('Retry')),
                  ],
                ),
              );
            }
            return ListenableBuilder(
              listenable: Listenable.merge([_filters, _saved]),
              builder: (context, _) => Column(
                children: [
                  if (widget.repository is ApiActivityRepository &&
                      (widget.repository as ApiActivityRepository).offline)
                    const MaterialBanner(
                      content: Text('Offline — showing saved results'),
                      actions: [SizedBox.shrink()],
                    ),
                  Expanded(
                    child: _buildFeed(context, snapshot.data ?? const []),
                  ),
                ],
              ),
            );
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: AppSpacing.pageMargin,
          child: Center(
            child: _MapPill(
              onTap: () => openMap(
                context,
                _filters,
                widget.repository,
                _saved,
                recent: widget.recent,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeed(BuildContext context, List<Activity> all) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final filters = _filters.state;
    final visible = _visible(all, filters);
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
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: _SearchBar(
              text: _searchText(filters),
              onFilters: () => _openFilters(all),
              onLocation: widget.onChooseCity,
            ),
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
                for (final (label, without) in _summary(filters)) ...[
                  _summaryChip(context, label, () => _filters.apply(without)),
                  const SizedBox(width: AppSpacing.x2),
                ],
                const SizedBox(width: AppSpacing.x2),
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
            child: _QuizCard(
              onTap: () => openMoodQuiz(context, _filters, widget.repository),
            ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          if (count == 0)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              child: _EmptyState(
                onClear: filters.isDefault && _category == 0
                    ? null
                    : _clearFilters,
              ),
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
                  favourite: _saved.isSaved(a.id),
                  onTap: () => openActivityDetail(
                    context,
                    a,
                    _saved,
                    repository: widget.repository,
                    recent: widget.recent,
                  ),
                  onToggleFavourite: () => _saved.toggle(a),
                ),
              ),
        ],
      ),
    );
  }

  Widget _summaryChip(BuildContext context, String label, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    return FeedChip(
      key: Key('summary-$label'),
      label: label,
      icon: LucideIcons.check,
      selected: true,
      fill: scheme.secondaryContainer,
      foreground: scheme.onSurface,
      borderColor: scheme.secondary,
      onTap: onTap,
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.text,
    required this.onFilters,
    this.onLocation,
  });

  final String text;
  final VoidCallback onFilters;
  final VoidCallback? onLocation;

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
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (onLocation != null)
              IconButton(
                key: const Key('locationPickerButton'),
                tooltip: 'Choose city',
                onPressed: onLocation,
                icon: const Icon(LucideIcons.mapPin),
              ),
            Semantics(
              container: true,
              button: true,
              label: 'Filters',
              child: ExcludeSemantics(
                child: InkResponse(
                  key: const Key('filtersButton'),
                  onTap: onFilters,
                  radius: 22,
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

  final VoidCallback? onClear;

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
            onClear == null
                ? 'No activities available right now'
                : 'No spots match these filters',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (onClear != null) const SizedBox(height: AppSpacing.x4),
          if (onClear != null)
            FeedChip(
              label: 'Clear filters',
              fill: scheme.primary,
              foreground: scheme.onPrimary,
              onTap: onClear!,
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
