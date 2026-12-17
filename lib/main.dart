import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/api/me_client.dart';
import 'core/api/sync_client.dart';
import 'core/auth/auth_service.dart';
import 'core/auth/supabase_auth_service.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/activities/data/api_activity_repository.dart';
import 'features/activities/data/sample_activity_repository.dart';
import 'features/shell/presentation/app_shell.dart';
import 'features/location/location_service.dart';
import 'features/shell/data/app_update_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Resolves the build config before the first frame: a bad ACTIVITY_SOURCE
  // stops the app here, not on a screen.
  final config = AppConfig.fromEnvironment();
  final authService = await _createAuthService(config);
  runApp(
    _SessionRestorer(
      authService: authService,
      child: SidequestApp(
        config: config,
        authService: authService,
        locationService: GeolocatorLocationService(),
        showLocationRationale: true,
      ),
    ),
  );
}

/// Supabase starts only when both settings are present. Any failure leaves
/// the app without accounts, never blocks it.
Future<AuthService> _createAuthService(AppConfig config) async {
  if (!config.authAvailable) return const DisabledAuthService();
  try {
    await Supabase.initialize(
      url: config.supabaseUrl.trim(),
      publishableKey: config.supabasePublishableKey.trim(),
    );
    final service = SupabaseAuthService.fromInstance();
    await service.restoreSession();
    return service;
  } catch (_) {
    return const DisabledAuthService();
  }
}

/// Restores an existing session when the app comes back to the foreground.
class _SessionRestorer extends StatefulWidget {
  const _SessionRestorer({required this.authService, required this.child});

  final AuthService authService;
  final Widget child;

  @override
  State<_SessionRestorer> createState() => _SessionRestorerState();
}

class _SessionRestorerState extends State<_SessionRestorer>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.authService.restoreSession();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class SidequestApp extends StatelessWidget {
  const SidequestApp({
    this.config,
    this.authService = const DisabledAuthService(),
    this.locationService,
    this.showLocationRationale = false,
    super.key,
  });

  final AppConfig? config;

  /// Account sign-in, used by the Profile tab.
  final AuthService authService;
  final LocationService? locationService;
  final bool showLocationRationale;

  /// Saved spots sync only with the API source, an address and accounts.
  SyncClient? _syncClient() {
    final c = config;
    if (c == null ||
        c.activitySource != ActivitySource.api ||
        c.apiBaseUrl.trim().isEmpty ||
        !authService.isAvailable) {
      return null;
    }
    return SyncClient(auth: authService, baseUrl: c.apiBaseUrl);
  }

  /// Account deletion needs the same conditions as sync.
  MeClient? _meClient() {
    final c = config;
    if (c == null ||
        c.activitySource != ActivitySource.api ||
        c.apiBaseUrl.trim().isEmpty ||
        !authService.isAvailable) {
      return null;
    }
    return MeClient(auth: authService, baseUrl: c.apiBaseUrl);
  }

  @override
  Widget build(BuildContext context) {
    final error = config?.configurationError;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sidequest',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: error != null
          ? Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(error, textAlign: TextAlign.center),
                  ),
                ),
              ),
            )
          : AppShell(
              authService: authService,
              locationService: locationService,
              showLocationRationale: showLocationRationale,
              syncClient: _syncClient(),
              meClient: _meClient(),
              privacyPolicyUri: config?.privacyPolicyUri,
              feedbackUri: config?.feedbackUri,
              updateClient: config?.activitySource == ActivitySource.api
                  ? HttpAppUpdateClient(baseUrl: config!.apiBaseUrl)
                  : null,
              repository: config?.activitySource == ActivitySource.api
                  ? ApiActivityRepository(baseUrl: config!.apiBaseUrl)
                  : const SampleActivityRepository(),
            ),
    );
  }
}
