import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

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
import 'app_header.dart';
import 'tab_placeholder.dart';
import '../data/app_update_client.dart';

/// Root shell with four tabs, centred in a phone-width column.
///
/// [IndexedStack] keeps every tab mounted, so each tab keeps its state
/// when the user switches away and back.
class AppShell extends StatefulWidget {
  const AppShell({
    this.repository = const SampleActivityRepository(),
    this.preferences,
    this.updateClient,
    this.buildNumber,
    super.key,
  });

  final ActivityRepository repository;

  /// Profile preferences. The shell creates and owns one when null.
  final PreferencesController? preferences;
  final AppUpdateClient? updateClient;
  final int? buildNumber;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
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
  final RecentlyViewedController _recent = RecentlyViewedController();
  final VibeDefaultsController _defaults = VibeDefaultsController();
  int _selectedIndex = 0;
  AppUpdateInfo? _updateInfo;
  bool _forceUpdate = false;
  bool _showBanner = false;
  DateTime? _lastCheck;
  bool _checking = false;

  int get _buildNumber => widget.buildNumber ?? int.tryParse(appBuild) ?? 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preferences.load();
    _saved.load();
    _recent.load();
    _loadDefaults();
    _checkForUpdate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkForUpdate();
  }

  Future<void> _checkForUpdate() async {
    final client = widget.updateClient;
    final now = DateTime.now();
    if (client == null ||
        _checking ||
        (_lastCheck != null &&
            now.difference(_lastCheck!) < const Duration(hours: 1))) {
      return;
    }
    _checking = true;
    _lastCheck = now;
    try {
      final info = await client.fetch();
      if (!mounted) return;
      final required = _buildNumber < info.minBuild;
      final newer = !required && _buildNumber < info.latestBuild;
      final prefs = SharedPreferencesAsync();
      final dismissed = await prefs.getInt(
        'update.dismissed.${info.latestBuild}',
      );
      setState(() {
        _updateInfo = info;
        _forceUpdate = required;
        _showBanner = newer && dismissed != 1;
      });
    } on Object {
      // An offline or failed update check must never prevent app use.
    } finally {
      _checking = false;
    }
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
    WidgetsBinding.instance.removeObserver(this);
    _preferences.dispose();
    _filters.dispose();
    _saved.dispose();
    _recent.dispose();
    _defaults.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_forceUpdate) return UpdateRequiredScreen(info: _updateInfo!);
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
                if (_showBanner && _updateInfo != null)
                  UpdateAvailableBanner(
                    info: _updateInfo!,
                    onDismiss: () async {
                      await SharedPreferencesAsync().setInt(
                        'update.dismissed.${_updateInfo!.latestBuild}',
                        1,
                      );
                      if (mounted) setState(() => _showBanner = false);
                    },
                  ),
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

class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({required this.info, super.key});
  final AppUpdateInfo info;

  Future<void> _openStore() async {
    final raw = info.storeUrl;
    final uri = raw == null ? null : Uri.tryParse(raw);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.system_update, size: 56),
              const SizedBox(height: AppSpacing.x6),
              Text(
                'Update Sidequest',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                info.message ?? 'A newer version is needed to keep exploring.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.x4),
              FilledButton(
                onPressed: _openStore,
                child: const Text('Update now'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class UpdateAvailableBanner extends StatelessWidget {
  const UpdateAvailableBanner({
    required this.info,
    required this.onDismiss,
    super.key,
  });
  final AppUpdateInfo info;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.x1,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(info.message ?? 'A new Sidequest update is available.'),
          ),
          TextButton(
            onPressed: () async {
              final uri = info.storeUrl == null
                  ? null
                  : Uri.tryParse(info.storeUrl!);
              if (uri != null && await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: const Text('Update'),
          ),
          IconButton(
            tooltip: 'Dismiss update',
            onPressed: onDismiss,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    ),
  );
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
