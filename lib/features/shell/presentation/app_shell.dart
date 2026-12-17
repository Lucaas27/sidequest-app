import 'dart:async';

import '../../../core/auth/auth_service.dart';
import '../../../core/api/me_client.dart';
import '../../../core/api/sync_client.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_spacing.dart';
import '../../activities/data/sample_activity_repository.dart';
import '../../activities/domain/activity_repository.dart';
import '../../discovery/application/filter_controller.dart';
import '../../discovery/application/saved_controller.dart';
import '../../discovery/application/saved_sync.dart';
import '../../discovery/presentation/discovery_feed.dart';
import '../../discovery/presentation/filters_sheet.dart';
import '../../discovery/presentation/host_site_launcher.dart';
import '../../discovery/presentation/saved_spots_screen.dart';
import '../../discovery/presentation/discovery_destinations.dart';
import '../../profile/application/delete_my_data.dart';
import '../../profile/application/onboarding_controller.dart';
import '../../profile/application/preferences_controller.dart';
import '../../profile/application/preferences_sync.dart';
import '../../profile/application/recently_viewed_controller.dart';
import '../../profile/application/vibe_defaults_controller.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../location/location_controller.dart';
import '../../location/location_service.dart';
import '../../../core/market/launch_cities.dart';
import 'app_header.dart';
import 'welcome_screen.dart';
import '../data/app_update_client.dart';

/// Root shell with four tabs, centred in a phone-width column.
///
/// [IndexedStack] keeps every tab mounted, so each tab keeps its state
/// when the user switches away and back.
class AppShell extends StatefulWidget {
  const AppShell({
    this.repository = const SampleActivityRepository(),
    this.preferences,
    this.onboarding,
    this.locationService,
    this.showLocationRationale = false,
    this.updateClient,
    this.buildNumber,
    this.authService = const DisabledAuthService(),
    this.syncClient,
    this.meClient,
    this.privacyPolicyUri,
    this.linkLauncher = const UrlLauncherHostSiteLauncher(),
    super.key,
  });

  final ActivityRepository repository;

  /// Public privacy policy page. Null hides the Profile link.
  final Uri? privacyPolicyUri;
  final HostSiteLauncher linkLauncher;

  /// Profile preferences. The shell creates and owns one when null.
  final PreferencesController? preferences;

  /// Whether the welcome page was shown. The shell creates one when null.
  final OnboardingController? onboarding;
  final LocationService? locationService;
  final bool showLocationRationale;
  final AppUpdateClient? updateClient;
  final int? buildNumber;
  final AuthService authService;

  /// Copies saved spots to the account. Null keeps them on the phone only.
  final SyncClient? syncClient;

  /// Deletes the account from the Profile tab. Null means the server cannot
  /// be asked, so "Delete my data" removes nothing for a signed-in person.
  final MeClient? meClient;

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
  late final SavedSync _sync = SavedSync(
    saved: _saved,
    auth: widget.authService,
    client: widget.syncClient,
  );
  late final PreferencesController _preferences =
      widget.preferences ?? PreferencesController();
  late final OnboardingController _onboarding =
      widget.onboarding ?? OnboardingController();
  late final LocationController _location = LocationController(
    service: widget.locationService ?? const PreviewLocationService(),
  );
  final RecentlyViewedController _recent = RecentlyViewedController();
  final VibeDefaultsController _defaults = VibeDefaultsController();
  late final PreferencesSync _prefsSync = PreferencesSync(
    preferences: _preferences,
    defaults: _defaults,
    auth: widget.authService,
    client: widget.syncClient,
  );
  late final Future<void> _onboardingLoaded;
  int _selectedIndex = 0;
  bool _locationPreferenceReady = false;
  bool _lastLocationEnabled = true;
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
    _onboardingLoaded = _onboarding.load();
    final prefsLoaded = _preferences.load();
    _preferences.addListener(_locationPreferenceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareLocation());
    _sync.start(_saved.load());
    _recent.load();
    final defaultsLoaded = _loadDefaults();
    _prefsSync.start(Future.wait([prefsLoaded, defaultsLoaded]));
    _checkForUpdate();
    widget.authService.restoreSession();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkForUpdate();
      widget.authService.restoreSession();
      _sync.resume();
      _prefsSync.resume();
    }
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

  Future<void> _prepareLocation() async {
    // The welcome comes first, before the location question.
    await _onboardingLoaded;
    if (!_onboarding.seen) {
      final done = Completer<void>();
      void listener() {
        if (_onboarding.seen && !done.isCompleted) done.complete();
      }

      _onboarding.addListener(listener);
      await done.future;
      _onboarding.removeListener(listener);
    }
    if (!mounted) return;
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

  /// Runs "Delete my data". A signed-in person's phone is cleared only after
  /// the server confirms the account is gone, because pending changes would
  /// otherwise go to whichever account signs in next.
  Future<DeleteDataOutcome> _deleteMyData({required bool signedIn}) async {
    if (!signedIn) {
      await _clearDeviceData();
      return DeleteDataOutcome.deviceCleared;
    }
    final client = widget.meClient;
    if (client == null) return DeleteDataOutcome.unavailable;
    switch (await client.deleteAccount()) {
      case DeleteResult.deleted:
        await _clearDeviceData();
        await widget.authService.signOut();
        return DeleteDataOutcome.accountDeleted;
      case DeleteResult.signedOut:
        return DeleteDataOutcome.signedOut;
      case DeleteResult.unavailable:
        return DeleteDataOutcome.unavailable;
      case DeleteResult.failed:
        return DeleteDataOutcome.failed;
    }
  }

  /// Removes everything Sidequest keeps on the phone: saved spots and their
  /// pending changes, recent views, defaults, the location setting and chosen
  /// city, and the sync flag. Stops the sync timers first.
  Future<void> _clearDeviceData() async {
    _sync.stop();
    final defaultsApplied = _filters.state == _defaults.state;
    await _saved.clear();
    await _recent.clear();
    await _defaults.clear();
    await _preferences.clear();
    await _location.clear();
    await _onboarding.clear();
    await _prefsSync.stop();
    if (defaultsApplied) _filters.reset();
  }

  @override
  void dispose() {
    _preferences.removeListener(_locationPreferenceChanged);
    WidgetsBinding.instance.removeObserver(this);
    _preferences.dispose();
    _onboarding.dispose();
    _location.dispose();
    _filters.dispose();
    _sync.dispose();
    _prefsSync.dispose();
    _saved.dispose();
    _recent.dispose();
    _defaults.dispose();
    super.dispose();
  }

  static const int _quizIndex = 1;

  /// The Mood Quiz tab opens the quiz page. Finishing or skipping it pops
  /// back to Explore with the answers applied to the shared filters.
  void _onTabSelected(int index) {
    if (index == _quizIndex) {
      setState(() => _selectedIndex = 0);
      openMoodQuiz(context, _filters, widget.repository);
      return;
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_forceUpdate) return UpdateRequiredScreen(info: _updateInfo!);
    // The shell stays mounted under the welcome page, so the feed and the
    // location step start in their normal order. Offstage hides it from the
    // screen, touches and screen readers until the welcome is done.
    return ListenableBuilder(
      listenable: _onboarding,
      builder: (context, _) {
        final welcome = _onboarding.loaded && !_onboarding.seen;
        return Stack(
          children: [
            Positioned.fill(
              child: Offstage(offstage: welcome, child: _buildShell(context)),
            ),
            // Covers the shell for the moment the stored flag is read, so a
            // first launch never flashes the feed.
            if (!_onboarding.loaded)
              Positioned.fill(child: ColoredBox(color: scheme.surface)),
            if (welcome)
              Positioned.fill(
                child: ColoredBox(
                  color: scheme.surfaceContainer,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxColumnWidth,
                      ),
                      child: WelcomeScreen(onContinue: _onboarding.markSeen),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildShell(BuildContext context) {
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
                        location: _location,
                        onChooseCity: _showCityPicker,
                      ),
                      // The quiz opens as its own page from the tab, so this
                      // slot is never shown: Explore stays selected.
                      const SizedBox.shrink(),
                      SavedSpotsScreen(
                        saved: _saved,
                        repository: widget.repository,
                        recent: _recent,
                        onBrowse: () => _onTabSelected(0),
                        authService: widget.authService,
                      ),
                      ProfileScreen(
                        authService: widget.authService,
                        preferences: _preferences,
                        saved: _saved,
                        recent: _recent,
                        defaults: _defaults,
                        onDeleteData: _deleteMyData,
                        privacyPolicyUri: widget.privacyPolicyUri,
                        linkLauncher: widget.linkLauncher,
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
              onSelected: _onTabSelected,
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
