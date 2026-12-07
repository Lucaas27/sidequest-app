import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/presentation/app_shell.dart';

void main() {
  // Resolves the build config before the first frame: a bad ACTIVITY_SOURCE
  // stops the app here, not on a screen.
  AppConfig.fromEnvironment();
  runApp(const SidequestApp());
}

class SidequestApp extends StatelessWidget {
  const SidequestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sidequest',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AppShell(),
    );
  }
}
