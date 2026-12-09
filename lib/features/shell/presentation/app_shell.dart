import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../activities/data/sample_activity_repository.dart';
import '../../activities/domain/activity_repository.dart';
import '../../discovery/application/filter_controller.dart';
import '../../discovery/application/saved_controller.dart';
import '../../discovery/presentation/discovery_feed.dart';
import '../../discovery/presentation/filters_sheet.dart';
import '../../discovery/presentation/saved_spots_screen.dart';
import '../../discovery/presentation/discovery_destinations.dart';
import '../../profile/application/preferences_controller.dart';
import '../../profile/application/recently_viewed_controller.dart';
import '../../profile/application/vibe_defaults_controller.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../location/location_controller.dart';
import '../../location/location_service.dart';
import '../../../core/market/launch_cities.dart';
import 'app_header.dart';
import 'tab_placeholder.dart';

/// Root shell with four tabs, centred in a phone-width column.
///
/// [IndexedStack] keeps every tab mounted, so each tab keeps its state
/// when the user switches away and back.
class AppShell extends StatefulWidget {
  const AppShell({
    this.repository = const SampleActivityRepository(),
    this.preferences,
    this.locationService,
    this.showLocationRationale = false,
    super.key,
  });

  final ActivityRepository repository;

  /// Profile preferences. The shell creates and owns one when null.
  final PreferencesController? preferences;
  final LocationService? locationService;
  final bool showLocationRationale;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<_ShellTab> _tabs = [
    _ShellTab(label: 'Explore', icon: LucideIcons.compass),
    _ShellTab(label: 'Mood Quiz', icon: LucideIcons.sparkles),
    _ShellTab(label: 'Saved', icon: LucideIcons.bookmark),
    _ShellTab(label: 'Profile', icon: LucideIcons.user),
  ];

  final FilterController _filters = FilterController();
  final SavedController _saved = SavedController();
  late final PreferencesController _preferences =
      widget.preferences ?? PreferencesController();
  late final LocationController _location = LocationController(
    service: widget.locationService ?? const PreviewLocationService(),
  );
  final RecentlyViewedController _recent = RecentlyViewedController();
  final VibeDefaultsController _defaults = VibeDefaultsController();
  int _selectedIndex = 0;
  bool _locationPreferenceReady = false;
  bool _lastLocationEnabled = true;

  @override
  void initState() {
    super.initState();
    _preferences.load();
    _preferences.addListener(_locationPreferenceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareLocation());
    _saved.load();
    _recent.load();
    _loadDefaults();
  }

  Future<void> _prepareLocation() async {
    await _preferences.load();
    var chooseCity = !_preferences.locationServices;
    if (widget.showLocationRationale &&
        _preferences.locationServices &&
        mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Find activities near you'),
          content: const Text(
            'Allow location while using Sidequest to search nearby. You can choose a city instead.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Choose a city'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (proceed != true) {
        chooseCity = true;
        await _preferences.setLocationServices(false);
      }
    }
    await _location.load(enabled: _preferences.locationServices);
    _lastLocationEnabled = _preferences.locationServices;
    _locationPreferenceReady = true;
    if (mounted &&
        (_location.needsCityPicker ||
            (chooseCity && !_location.hasChosenCity))) {
      _showCityPicker();
    }
  }

  void _locationPreferenceChanged() {
    if (!_locationPreferenceReady ||
        _lastLocationEnabled == _preferences.locationServices) {
      return;
    }
    _lastLocationEnabled = _preferences.locationServices;
    _syncLocationPreference();
  }

  Future<void> _syncLocationPreference() async {
    final enabled = _preferences.locationServices;
    if (enabled && widget.showLocationRationale && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Find activities near you'),
          content: const Text(
            'Allow location while using Sidequest to search nearby. You can choose a city instead.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Choose a city'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (proceed != true) {
        await _preferences.setLocationServices(false);
        await _location.refresh(enabled: false);
        _showCityPicker();
        return;
      }
    }
    await _location.refresh(enabled: enabled);
    if (!enabled && mounted) _showCityPicker();
    if (enabled && _location.needsCityPicker && mounted) _showCityPicker();
  }

  Future<void> _showCityPicker() async {
    final city = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose your city'),
        children: [
          for (final city in launchCities.keys)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, city),
              child: Text(city),
            ),
        ],
      ),
    );
    if (city != null) await _location.selectCity(city);
  }

  /// Applies the stored defaults to the feed, unless the user already changed
  /// the filters while the read was running.
  Future<void> _loadDefaults() async {
    if (await _defaults.load() && _filters.state.isDefault) {
      _filters.apply(_defaults.state);
    }
  }

  @override
  void dispose() {
    _preferences.removeListener(_locationPreferenceChanged);
    _preferences.dispose();
    _location.dispose();
    _filters.dispose();
    _saved.dispose();
    _recent.dispose();
    _defaults.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      // Neutral tone around the column on wide windows.
      color: scheme.surfaceContainer,
      child: Center(
        child: ConstrainedBox(
          key: const Key('shellColumn'),
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxColumnWidth,
          ),
          child: Scaffold(
            body: Column(
              children: [
                const AppHeader(),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      DiscoveryFeed(
                        repository: widget.repository,
                        filters: _filters,
                        saved: _saved,
                        recent: _recent,
                        location: _location,
                        onChooseCity: _showCityPicker,
                      ),
                      TabPlaceholder(title: _tabs[1].label),
                      SavedSpotsScreen(
                        saved: _saved,
                        repository: widget.repository,
                        recent: _recent,
                      ),
                      ProfileScreen(
                        preferences: _preferences,
                        saved: _saved,
                        recent: _recent,
                        defaults: _defaults,
                        onOpenActivity: (a) => openActivityDetail(
                          context,
                          a,
                          _saved,
                          repository: widget.repository,
                          recent: _recent,
                        ),
                        onEditDefaults: () => showDefaultsSheet(
                          context,
                          initial: _defaults.state,
                          onSave: _defaults.save,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: _BottomBar(
              tabs: _tabs,
              selectedIndex: _selectedIndex,
              onSelected: (index) => setState(() => _selectedIndex = index),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_ShellTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: _BottomBarItem(
                  tab: tabs[i],
                  selected: i == selectedIndex,
                  onTap: () => onSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _ShellTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(tab.icon, color: color, size: 24),
              const SizedBox(height: AppSpacing.x1),
              Text(
                tab.label,
                style: theme.textTheme.labelMedium?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
