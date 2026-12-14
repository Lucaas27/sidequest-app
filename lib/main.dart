import 'package:material_ui/material_ui.dart';

import 'core/auth/auth_service.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/activities/data/api_activity_repository.dart';
import 'features/activities/data/sample_activity_repository.dart';
import 'features/shell/presentation/app_shell.dart';
import 'features/location/location_service.dart';
import 'features/shell/data/app_update_client.dart';

void main() {
  // Resolves the build config before the first frame: a bad ACTIVITY_SOURCE
  // stops the app here, not on a screen.
  final config = AppConfig.fromEnvironment();
  runApp(
    SidequestApp(
      config: config,
      // Real sign-in arrives with the Supabase service; until then the
      // app is always signed out.
      authService: const DisabledAuthService(),
      locationService: GeolocatorLocationService(),
      showLocationRationale: true,
    ),
  );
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
