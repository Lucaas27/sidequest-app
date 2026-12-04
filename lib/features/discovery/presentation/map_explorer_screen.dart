import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../activities/domain/activity.dart';
import '../application/saved_controller.dart';
import 'activity_map_surface.dart';
import 'discovery_destinations.dart';
import 'feed_categories.dart';
import 'feed_chip.dart';
import 'google_map_surface.dart';
import 'map_explorer_widgets.dart';
import 'maps_config.dart';

/// Map Explorer: price pins for the [activities] the feed shows, category
/// pills and a card for the selected spot.
class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({
    required this.activities,
    required this.saved,
    this.surfaceBuilder,
    super.key,
  });

  final List<Activity> activities;
  final SavedController saved;

  /// The map surface. Defaults to the Google map when a key is configured,
  /// otherwise the fallback map.
  final ActivityMapSurfaceBuilder? surfaceBuilder;

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  /// Height the List button and the card cover at the bottom of the map.
  static const double _overlayHeight = 44 + 12 + 130 + AppSpacing.x4;

  int _category = 0;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.activities.isEmpty ? null : widget.activities.first.id;
  }

  List<Activity> get _visible => [
    for (final a in widget.activities)
      if (mapCategories[_category].matches(a.category)) a,
  ];

  Activity? get _selected {
    for (final a in _visible) {
      if (a.id == _selectedId) return a;
    }
    return null;
  }

  void _selectCategory(int index) {
    setState(() {
      _category = index;
      if (_selected == null) {
        final visible = _visible;
        _selectedId = visible.isEmpty ? null : visible.first.id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visible = _visible;
    final selected = _selected;
    final builder =
        widget.surfaceBuilder ??
        (MapsConfig.hasKey ? GoogleMapSurface.new : FallbackMapSurface.new);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxColumnWidth,
            ),
            child: Column(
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
                      Text('Map', style: theme.textTheme.headlineMedium),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageMargin,
                    vertical: AppSpacing.x2,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < mapCategories.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.x2),
                        FeedChip(
                          key: Key('map-category-${mapCategories[i].label}'),
                          label: mapCategories[i].label,
                          icon: mapCategories[i].icon,
                          selected: i == _category,
                          fill: i == _category
                              ? scheme.onSurface
                              : scheme.surfaceContainerLowest,
                          foreground: i == _category
                              ? scheme.surface
                              : scheme.onSurface,
                          borderColor: i == _category
                              ? null
                              : scheme.outlineVariant,
                          onTap: () => _selectCategory(i),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        Positioned.fill(
                          child: builder(
                            activities: visible,
                            selectedId: selected?.id,
                            onSelect: (id) => setState(() => _selectedId = id),
                            padding: EdgeInsets.only(
                              top: 44 + AppSpacing.x2,
                              bottom: selected == null
                                  ? AppSpacing.x4
                                  : _overlayHeight,
                            ),
                          ),
                        ),
                        Positioned(
                          left: box.maxWidth * 0.48 - 8,
                          top: box.maxHeight * 0.54 - 8,
                          child: const UserDot(),
                        ),
                        const Positioned(
                          top: AppSpacing.x2,
                          right: AppSpacing.x4,
                          child: MyLocationButton(),
                        ),
                        if (selected == null)
                          const Positioned.fill(child: MapEmptyMessage())
                        else
                          Positioned(
                            left: AppSpacing.x4,
                            right: AppSpacing.x4,
                            bottom: AppSpacing.x4,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FeedChip(
                                  key: const Key('listButton'),
                                  label: 'List',
                                  icon: LucideIcons.list,
                                  fill: scheme.onSurface,
                                  foreground: scheme.surface,
                                  onTap: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(height: 12),
                                SelectedSpotCard(
                                  key: const Key('spotCard'),
                                  activity: selected,
                                  onTap: () => openActivityDetail(
                                    context,
                                    selected,
                                    widget.saved,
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
            ),
          ),
        ),
      ),
    );
  }
}
