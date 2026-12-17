import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/wording/connection_wording.dart';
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
import 'compact_activity_card.dart';
import 'featured_photo.dart';
import 'discovery_destinations.dart';
import 'feed_chip.dart';
import '../../profile/application/recently_viewed_controller.dart';
import 'filters_sheet.dart';
import '../../location/location_controller.dart';
import '../../location/location_service.dart';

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
  List<Activity>? _items;
  Object? _error;
  // Set while old results stay on screen because a newer answer did not
  // arrive. [_staleAt] is when those results were fetched, if known.
  bool _stale = false;
  DateTime? _staleAt;
  DateTime? _shownAt;
  bool _refreshing = false;
  String? _cursor;
  bool _loadingMore = false;
  bool _moreFailed = false;
  int _generation = 0;
  Timer? _debounce;
  ActivityQuery? _loadedQuery;
  String _search = '';
  ActivityQuery get _activityQuery {
    var state = _filters.state;
    final category = _category == 0
        ? null
        : switch (_category) {
            1 => 'Creative',
            2 => 'Outdoors',
            _ => 'Food & coffee',
          };
    if (category != null && state.moods.isEmpty) {
      state = state.copyWith(moods: {category});
    }
    return state.toQuery(
      location: widget.location?.point,
      text: _search.trim(),
      category: category,
    );
  }

  void _scheduleSearch() {
    _debounce?.cancel();
    ++_generation;
    _cursor = null;
    _loadingMore = false;
    _debounce = Timer(const Duration(milliseconds: 400), _reload);
  }

  @override
  void initState() {
    super.initState();
    widget.location?.addListener(_locationChanged);
    _filters.addListener(_scheduleSearch);
    _reload();
  }

  void _locationChanged() {
    if (!_locationLoaded) {
      _locationLoaded = true;
      return;
    }
    if (!mounted) return;
    // Choosing the city the results already come from changes nothing, so do
    // not ask the API for the same list again.
    final shown = _loadedQuery?.location;
    final now = widget.location?.point;
    if (_items != null &&
        shown != null &&
        now != null &&
        shown.latitude == now.latitude &&
        shown.longitude == now.longitude) {
      return;
    }
    _reload();
  }

  Future<(List<Activity>, String?)> _fetchFirst(ActivityQuery query) async {
    await widget.location?.ready;
    final repo = widget.repository;
    late final List<Activity> activities;
    String? cursor;
    if (repo is PagedActivityRepository) {
      final page = await repo.searchPage(query);
      activities = page.items;
      cursor = page.cursor;
    } else {
      activities = await repo.search(query);
    }
    final location = widget.location;
    if (location != null &&
        location.devicePoint != null &&
        repo is ApiActivityRepository) {
      final area = await repo.reversePlace(location.point);
      if (mounted && area != _areaName) setState(() => _areaName = area);
    }
    return (
      [
        for (final activity in activities)
          if (location != null &&
              (repo is SampleActivityRepository ||
                  repo is ApiActivityRepository))
            activity.fromPoint(location.point)
          else
            activity,
      ],
      cursor,
    );
  }

  /// Loads the first page and replaces the current results when it completes.
  Future<void> _reload() async {
    final gen = ++_generation;
    if (_items != null && mounted) setState(() => _refreshing = true);
    try {
      await widget.location?.ready;
      final query = _activityQuery;
      final (items, cursor) = await _fetchFirst(query);
      if (!mounted || gen != _generation) return;
      setState(() {
        final repo = widget.repository;
        final old = repo is ApiActivityRepository && repo.offline;
        _stale = old;
        _staleAt = old ? repo.cachedAt : null;
        _shownAt = old ? repo.cachedAt : DateTime.now();
        _refreshing = false;
        _loadedQuery = query;
        _items = items;
        _cursor = cursor;
        _error = null;
        _loadingMore = false;
        _moreFailed = false;
      });
    } on Object catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _refreshing = false;
        _loadingMore = false;
        if (_items == null) {
          _error = e;
        } else {
          // Keep the list. Say it may be old instead of showing an error.
          _stale = true;
          _staleAt = _shownAt;
        }
      });
    }
  }

  void _retry() {
    setState(() => _error = null);
    _reload();
  }

  Future<void> _loadMore() async {
    final repo = widget.repository;
    final cursor = _cursor;
    if (repo is! PagedActivityRepository || cursor == null || _loadingMore) {
      return;
    }
    final gen = _generation;
    setState(() {
      _loadingMore = true;
      _moreFailed = false;
    });
    try {
      final page = await repo.searchPage(_loadedQuery!, cursor: cursor);
      if (!mounted || gen != _generation) return;
      setState(() {
        final seen = {for (final a in _items!) a.id};
        _items = [
          ..._items!,
          for (final a in page.items)
            if (seen.add(a.id)) a,
        ];
        _cursor = page.cursor;
        _loadingMore = false;
      });
    } on Object {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loadingMore = false;
        _moreFailed = true;
      });
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 &&
        n.metrics.axis == Axis.vertical &&
        n.metrics.extentAfter < 600 &&
        !_moreFailed) {
      _loadMore();
    }
    return false;
  }

  int _category = 0;

  /// Events whose large photo failed to load. They drop to the compact list.
  final Set<String> _failedFeatured = {};
  FilterController? _ownFilters;
  SavedController? _ownSaved;

  FilterController get _filters =>
      widget.filters ?? (_ownFilters ??= FilterController());

  SavedController get _saved =>
      widget.saved ?? (_ownSaved ??= SavedController());

  @override
  void dispose() {
    _debounce?.cancel();
    _filters.removeListener(_scheduleSearch);
    _ownFilters?.dispose();
    _ownSaved?.dispose();
    widget.location?.removeListener(_locationChanged);
    super.dispose();
  }

  List<Activity> _visible(List<Activity> all, FilterState filters) => [
    for (final a in all)
      if ((filters.neighbourhoods.isEmpty ||
              filters.neighbourhoods.contains(a.neighbourhood)) &&
          (widget.repository is ApiActivityRepository ||
              (_categories[_category].matches(a.category) &&
                  filters.matches(a))))
        a,
  ];

  void _clearFilters() {
    final categoryChanged = _category != 0;
    final oldFilters = _filters.state;
    setState(() => _category = 0);
    _filters.reset();
    if (categoryChanged && oldFilters == _filters.state) _scheduleSearch();
  }

  void _openFilters(List<Activity> all) => showFiltersSheet(
    context,
    controller: _filters,
    countFor: (draft) => _visible(all, draft).length,
    neighbourhoods: widget.repository is ApiActivityRepository
        ? []
        : ({
            for (final a in all)
              if (a.neighbourhood.isNotEmpty) a.neighbourhood,
            ..._filters.state.neighbourhoods,
          }.toList()..sort()),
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
    for (final n in f.neighbourhoods)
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
        Builder(
          builder: (context) {
            final items = _items;
            if (items == null && _error == null) {
              return const Center(
                child: CircularProgressIndicator(key: Key('feedLoading')),
              );
            }
            if (items == null) {
              return _MessageState(
                key: const Key('feedError'),
                icon: LucideIcons.wifiOff,
                title: 'Nothing loaded yet',
                hint:
                    'Sidequest needs a connection the first time. '
                    'Check your internet, then try again.',
                actionLabel: 'Retry',
                onAction: _retry,
                centered: true,
              );
            }
            return ListenableBuilder(
              listenable: Listenable.merge([_filters, _saved]),
              builder: (context, _) => Column(
                children: [
                  if (_refreshing)
                    const LinearProgressIndicator(
                      key: Key('feedRefreshing'),
                      minHeight: 2,
                    ),
                  if (_stale)
                    _StaleNote(
                      key: const Key('staleNote'),
                      at: _staleAt,
                      onRetry: _retry,
                    ),
                  Expanded(child: _buildFeed(context, items)),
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
                location: widget.location,
                searchText: _search.trim(),
                category: _activityQuery.category,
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
    // The one large photo is only for the plain feed: no filters, no category,
    // no search. It is never promoted in a filtered or searched result.
    final plain = filters.isDefault && _category == 0 && _search.trim().isEmpty;
    return RefreshIndicator(
      onRefresh: _reload,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final featured = plain
                ? pickFeatured(
                    visible,
                    frameWidth:
                        constraints.maxWidth - 2 * AppSpacing.pageMargin,
                    pixelRatio: MediaQuery.devicePixelRatioOf(context),
                    skip: _failedFeatured,
                  )
                : null;
            final rest = [
              for (final a in visible)
                if (a.id != featured?.id) a,
            ];
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.only(top: AppSpacing.x2),
                  sliver: SliverToBoxAdapter(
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
                            onSearch: (value) {
                              _search = value;
                              _scheduleSearch();
                            },
                            onLocation: widget.onChooseCity,
                          ),
                        ),
                        if (_cityShown)
                          _CityHeader(
                            city: widget.location!.city,
                            access: widget.location!.access,
                            onChange: widget.onChooseCity,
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
                                  onTap: () {
                                    if (_category == i) return;
                                    setState(() => _category = i);
                                    _scheduleSearch();
                                  },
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
                              for (final (label, without) in _summary(
                                filters,
                              )) ...[
                                _summaryChip(
                                  context,
                                  label,
                                  () => _filters.apply(without),
                                ),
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
                        if (featured != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.pageMargin,
                              0,
                              AppSpacing.pageMargin,
                              AppSpacing.cardGap,
                            ),
                            child: ActivityCard(
                              key: Key('card-${featured.id}'),
                              activity: featured,
                              photoUrl: featured.featuredImage!.url,
                              onPhotoFailed: () {
                                if (mounted) {
                                  setState(
                                    () => _failedFeatured.add(featured.id),
                                  );
                                }
                              },
                              favourite: _saved.isSaved(featured.id),
                              onTap: () => _open(context, featured),
                              onToggleFavourite: () => _saved.toggle(featured),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageMargin,
                          ),
                          child: _QuizCard(
                            onTap: () => openMoodQuiz(
                              context,
                              _filters,
                              widget.repository,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.cardGap),
                        if (count == 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.pageMargin,
                            ),
                            child: _MessageState(
                              key: const Key('feedEmpty'),
                              icon: LucideIcons.searchX,
                              title: filters.isDefault && _category == 0
                                  ? 'No activities available right now'
                                  : 'No spots match these filters',
                              actionLabel: filters.isDefault && _category == 0
                                  ? 'Try again'
                                  : 'Clear filters',
                              onAction: filters.isDefault && _category == 0
                                  ? _retry
                                  : _clearFilters,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverList.builder(
                  itemCount: rest.length,
                  itemBuilder: (context, i) {
                    final a = rest[i];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        0,
                        AppSpacing.pageMargin,
                        AppSpacing.x4,
                      ),
                      child: CompactActivityCard(
                        key: Key('card-${a.id}'),
                        activity: a,
                        favourite: _saved.isSaved(a.id),
                        onTap: () => _open(context, a),
                        onToggleFavourite: () => _saved.toggle(a),
                      ),
                    );
                  },
                ),
                SliverPadding(
                  // Room for the Map pill below the last card.
                  padding: const EdgeInsets.only(
                    bottom: 44 + 2 * AppSpacing.pageMargin,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        if (_loadingMore)
                          const Padding(
                            padding: EdgeInsets.all(AppSpacing.x4),
                            child: Center(
                              child: CircularProgressIndicator(
                                key: Key('feedLoadingMore'),
                              ),
                            ),
                          )
                        else if (_moreFailed)
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.x2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('Could not load more'),
                                TextButton(
                                  key: const Key('feedLoadMoreRetry'),
                                  onPressed: _loadMore,
                                  child: const Text('Retry'),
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
          },
        ),
      ),
    );
  }

  void _open(BuildContext context, Activity a) => openActivityDetail(
    context,
    a,
    _saved,
    repository: widget.repository,
    recent: widget.recent,
    distanceFromCity: _cityShown ? widget.location?.city : null,
  );

  /// True when results are measured from a city, not from the phone.
  bool get _cityShown =>
      widget.location != null && widget.location!.devicePoint == null;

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

/// Says which city the feed shows when the phone's position is not used, and
/// how to change that. It never says the results are near the person.
class _CityHeader extends StatelessWidget {
  const _CityHeader({required this.city, this.access, this.onChange});

  final String city;
  final LocationAccess? access;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final note = switch (access) {
      LocationAccess.denied =>
        'Location is off for Sidequest, so we show things in $city.',
      LocationAccess.permanentlyDenied =>
        'Location is off for Sidequest, so we show things in $city. You can '
            'turn it on in your phone\'s Settings.',
      LocationAccess.serviceOff =>
        'Location is switched off on this phone, so we show things in $city.',
      _ => null,
    };
    return Padding(
      key: const Key('cityHeader'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.x2,
        AppSpacing.pageMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'In $city',
                  key: const Key('cityHeaderText'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (onChange != null)
                TextButton(
                  key: const Key('changeCityButton'),
                  onPressed: onChange,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: const Text('Change'),
                ),
            ],
          ),
          if (note != null) ...[
            Text(note, key: const Key('locationNote'), style: muted),
            if (onChange != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const Key('locationNoteButton'),
                  onPressed: onChange,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: const Text('Choose a city'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.text,
    required this.onFilters,
    required this.onSearch,
    this.onLocation,
  });

  final String text;
  final VoidCallback onFilters;
  final ValueChanged<String> onSearch;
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
              child: TextField(
                key: const Key('discoverSearch'),
                onChanged: onSearch,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: text,
                  border: InputBorder.none,
                  counterText: '',
                  isDense: true,
                ),
                style: theme.textTheme.bodyMedium,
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

/// One inline line above old results, with a way to try again.
class _StaleNote extends StatelessWidget {
  const _StaleNote({required this.at, required this.onRetry, super.key});

  final DateTime? at;
  final VoidCallback onRetry;

  String? _when(BuildContext context) {
    final t = at?.toLocal();
    if (t == null) return null;
    final l10n = MaterialLocalizations.of(context);
    final time = l10n.formatTimeOfDay(TimeOfDay.fromDateTime(t));
    final now = DateTime.now();
    final today =
        t.year == now.year && t.month == now.month && t.day == now.day;
    return today ? time : '${l10n.formatMediumDate(t)}, $time';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.x2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              ConnectionWording.staleResults(_when(context)),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          TextButton(
            onPressed: onRetry,
            child: const Text(ConnectionWording.tryAgain),
          ),
        ],
      ),
    );
  }
}

/// Empty and error messages: an icon, what happened, a hint and one button.
class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    this.hint,
    required this.actionLabel,
    required this.onAction,
    this.centered = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final String actionLabel;
  final VoidCallback onAction;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final column = Padding(
      padding: EdgeInsets.only(
        top: centered ? AppSpacing.x6 : AppSpacing.x4,
        left: AppSpacing.pageMargin,
        right: AppSpacing.pageMargin,
        // Keeps the button clear of the floating Map pill.
        bottom: centered ? 0 : 44 + 2 * AppSpacing.pageMargin + AppSpacing.x6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.x2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (hint != null) ...[
            const SizedBox(height: AppSpacing.x1),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.x4),
          FeedChip(
            label: actionLabel,
            fill: scheme.primary,
            foreground: scheme.onPrimary,
            onTap: onAction,
          ),
        ],
      ),
    );
    return centered
        ? Center(child: SingleChildScrollView(child: column))
        : column;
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
