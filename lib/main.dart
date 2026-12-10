import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/auth/guest_auth.dart';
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
  GuestAuth? guestAuth;
  if (config.hasSupabaseConfig) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );
    guestAuth = GuestAuth(Supabase.instance.client);
    unawaited(guestAuth.ensureGuestSession());
  }
  runApp(
    SidequestApp(
      config: config,
      guestAuth: guestAuth,
      locationService: GeolocatorLocationService(),
      showLocationRationale: true,
    ),
  );
}

class SidequestApp extends StatelessWidget {
  const SidequestApp({
    this.config,
    this.guestAuth,
    this.locationService,
    this.showLocationRationale = false,
    super.key,
  });

  final AppConfig? config;
  final GuestAuth? guestAuth;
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
              locationService: locationService,
              showLocationRationale: showLocationRationale,
              updateClient: config?.activitySource == ActivitySource.api
                  ? HttpAppUpdateClient(baseUrl: config!.apiBaseUrl)
                  : null,
              repository: config?.activitySource == ActivitySource.api
                  ? ApiActivityRepository(
                      baseUrl: config!.apiBaseUrl,
                      accessToken: guestAuth?.accessToken,
                    )
                  : const SampleActivityRepository(),
            ),
    );
  }
}
