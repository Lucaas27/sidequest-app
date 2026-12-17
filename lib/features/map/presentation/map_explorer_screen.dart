import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/market/market.dart';
import '../../../core/market/launch_cities.dart';
import '../../activities/domain/activity_query.dart';
import '../../location/location_controller.dart';
import '../../../core/market/market_format.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_repository.dart';
import '../../discovery/application/filter_controller.dart';
import '../../discovery/application/saved_controller.dart';
import '../../profile/application/recently_viewed_controller.dart';
import '../../discovery/presentation/activity_format.dart';
import '../../discovery/presentation/activity_image.dart';
import '../../discovery/presentation/discovery_destinations.dart';
import '../../discovery/presentation/feed_chip.dart';
import 'map_surface.dart';

class _Mood {
  const _Mood(this.label, this.icon, this.matches);

  final String label;
  final IconData icon;
  final bool Function(String category) matches;
}

final List<_Mood> _moods = [
  _Mood('All spots', LucideIcons.layoutGrid, (_) => true),
  _Mood('Creative', LucideIcons.palette, (c) => c == 'Craft' || c == 'Music'),
  _Mood('Outdoors', LucideIcons.mountain, (c) => c == 'Outdoors'),
  _Mood('Food and drink', LucideIcons.utensils, (c) => c == 'Food and drink'),
];

/// Map Explorer: activity pins on a map, mood pills, and a card for the
/// selected pin. Shows the activities the applied filters allow.
class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({
    required this.repository,
    required this.filters,
    required this.saved,
    this.recent,
    this.location,
    this.searchText,
    this.category,
    this.surfaceBuilder = defaultMapSurface,
    super.key,
  });

  final ActivityRepository repository;
  final FilterController filters;
  final SavedController saved;
  final RecentlyViewedController? recent;
  final LocationController? location;
  final String? searchText;
  final String? category;
  final MapSurfaceBuilder surfaceBuilder;

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  late final ValueNotifier<GeoPoint> _centre = ValueNotifier(
    widget.location?.point ?? launchCities[launchMarket.city]!,
  );
  late GeoPoint _searchedCentre = _centre.value;
  late GeoPoint _cameraCentre = _centre.value;
  double _radius = 15;
  bool _moved = false;
  bool _loading = true;
  Object? _error;
  List<Activity> _activities = [];
  int _generation = 0;
  int _mood = 0;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _initialSearch();
  }

  Future<void> _initialSearch() async {
    await widget.location?.ready;
    if (!mounted) return;
    final point = widget.location?.point ?? _centre.value;
    _centre.value = point;
    _cameraCentre = point;
    await _search(point, null);
  }

  @override
  void dispose() {
    _centre.dispose();
    super.dispose();
  }

  Future<void> _search(GeoPoint point, double? radius) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _moved = false;
      _searchedCentre = point;
    });
    var state = widget.filters.state;
    if (widget.category != null && state.moods.isEmpty) {
      state = state.copyWith(moods: {widget.category!});
    }
    final base = state.toQuery(
      location: point,
      text: widget.searchText,
      category: widget.category,
    );
    final query = ActivityQuery(
      location: point,
      radiusKm: radius ?? base.radiusKm,
      from: base.from,
      until: base.until,
      maxPrice: base.maxPrice,
      currency: base.currency,
      moods: base.moods,
      text: base.text,
      neighbourhoods: base.neighbourhoods,
      category: base.category,
    );
    try {
      final results = await widget.repository.search(query);
      if (!mounted || generation != _generation) return;
      setState(() {
        _activities = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _onMove(GeoPoint point, double width, double radius) {
    _cameraCentre = point;
    _radius = radius;
    final lat = (point.latitude - _searchedCentre.latitude) * 111.32;
    final lng =
        (point.longitude - _searchedCentre.longitude) *
        111.32 *
        math.cos(point.latitude * math.pi / 180);
    final moved = width > 0 && math.sqrt(lat * lat + lng * lng) > width / 3;
    if (moved != _moved) setState(() => _moved = moved);
  }

  List<Activity> _visible(List<Activity> all) => [
    for (final a in all)
      if (_moods[_mood].matches(a.category)) a,
  ];

  String _searchText(FilterState f) {
    final budget = f.maxPrice < FilterOptions.defaultPrice
        ? budgetLabel(f.maxPrice, currency: f.currency)
        : budgetLabel(50, currency: f.currency);
    final moods = [
      for (final m in FilterOptions.moods)
        if (f.moods.contains(m)) m,
    ];
    return '${widget.location?.devicePoint != null ? 'Near you' : (widget.location?.city ?? launchMarket.city)} · $budget · '
        '${moods.isEmpty ? 'Any mood' : moods.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.filters, widget.saved]),
          builder: (context, _) => _buildBody(context, _activities),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<Activity> all) {
    final scheme = Theme.of(context).colorScheme;
    final visible = _visible(all);
    Activity? selected;
    for (final a in visible) {
      if (a.id == _selectedId) selected = a;
    }
    selected ??= visible.isEmpty ? null : visible.first;
    final selectedId = selected?.id;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxColumnWidth),
        child: Column(
          children: [
            _Header(
              text: _searchText(widget.filters.state),
              mood: _mood,
              onMood: (i) => setState(() => _mood = i),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: widget.surfaceBuilder(
                      context,
                      all,
                      visible,
                      selectedId,
                      (id) => setState(() => _selectedId = id),
                      _centre,
                      _onMove,
                    ),
                  ),
                  if (_moved)
                    Positioned(
                      top: AppSpacing.x4,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: FeedChip(
                          key: const Key('searchThisArea'),
                          label: 'Search this area',
                          fill: scheme.onSurface,
                          foreground: scheme.surface,
                          icon: LucideIcons.search,
                          onTap: () => _search(_cameraCentre, _radius),
                        ),
                      ),
                    ),
                  if (widget.location?.devicePoint != null)
                    Positioned(
                      right: AppSpacing.x4,
                      top: AppSpacing.x4,
                      child: IconButton.filledTonal(
                        key: const Key('mapMyLocation'),
                        tooltip: 'My location',
                        onPressed: () {
                          _centre.value = widget.location!.devicePoint!;
                        },
                        icon: const Icon(LucideIcons.locateFixed),
                      ),
                    ),
                  if (_loading)
                    const Center(
                      child: CircularProgressIndicator(key: Key('mapLoading')),
                    )
                  else if (_error != null)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Could not load spots',
                            key: Key('mapError'),
                          ),
                          TextButton(
                            onPressed: () => _search(_searchedCentre, _radius),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else if (visible.isEmpty)
                    Positioned(
                      left: AppSpacing.pageMargin,
                      right: AppSpacing.pageMargin,
                      top: AppSpacing.x8,
                      child: Text(
                        'No spots match these filters',
                        key: const Key('mapEmpty'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  // Keeps the card clear of the map's credit strip and the
                  // phone's home indicator.
                  Positioned(
                    left: AppSpacing.x4,
                    right: AppSpacing.x4,
                    bottom:
                        math.max(AppSpacing.x4, mapCreditHeight) +
                        MediaQuery.paddingOf(context).bottom,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FeedChip(
                          key: const Key('listPill'),
                          label: 'List',
                          icon: LucideIcons.list,
                          fill: scheme.onSurface,
                          foreground: scheme.surface,
                          horizontalPadding: AppSpacing.x5,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        if (selected != null) ...[
                          const SizedBox(height: AppSpacing.x4),
                          _SelectedCard(
                            activity: selected,
                            onTap: () => openActivityDetail(
                              context,
                              selected!,
                              widget.saved,
                              repository: widget.repository,
                              recent: widget.recent,
                              distanceFromCity:
                                  widget.location?.devicePoint == null
                                  ? widget.location?.city
                                  : null,
                            ),
                          ),
                        ],
                      ],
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

class _Header extends StatelessWidget {
  const _Header({required this.text, required this.mood, required this.onMood});

  final String text;
  final int mood;
  final ValueChanged<int> onMood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.x2,
          bottom: AppSpacing.x2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              child: Row(
                children: [
                  Semantics(
                    container: true,
                    button: true,
                    label: 'Back',
                    child: InkResponse(
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: ExcludeSemantics(
                          child: Icon(LucideIcons.arrowLeft, size: 24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x4,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.search,
                              size: 20,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.x2 + 4),
                            Expanded(
                              child: Text(
                                text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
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
            const SizedBox(height: AppSpacing.x2),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _moods.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.x2),
                    FeedChip(
                      key: Key('mapMood-${_moods[i].label}'),
                      label: _moods[i].label,
                      icon: _moods[i].icon,
                      selected: i == mood,
                      fill: i == mood
                          ? scheme.onSurface
                          : scheme.surfaceContainerLowest,
                      foreground: i == mood ? scheme.surface : scheme.onSurface,
                      borderColor: i == mood ? null : scheme.outlineVariant,
                      onTap: () => onMood(i),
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

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.activity, required this.onTap});

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = formatPriceLine(activity);
    return Semantics(
      container: true,
      button: true,
      label: 'View ${activity.title}',
      child: ExcludeSemantics(
        child: Material(
          key: const Key('selectedCard'),
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    key: const Key('selectedCardImage'),
                    borderRadius: BorderRadius.circular(AppRadii.standard),
                    child: SizedBox(
                      width: 96,
                      height: 96,
                      child: ActivityImage(activity: activity),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                activity.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                            if (activity.rating != null)
                              const SizedBox(width: AppSpacing.x2),
                            if (activity.rating != null)
                              Text(
                                '★ ${activity.rating!.toStringAsFixed(1)}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activity.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (activity.neighbourhood.isNotEmpty)
                              activity.neighbourhood,
                            formatDistance(activity.distanceKm),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (price != null) ...[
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
                              const SizedBox(width: AppSpacing.x2),
                            ],
                            Text(
                              'View spot →',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.secondary,
                              ),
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
