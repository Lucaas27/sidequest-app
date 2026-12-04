import 'package:material_ui/material_ui.dart';

import 'core/layout/phone_column.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/presentation/app_shell.dart';

void main() => runApp(const SidequestApp());

class SidequestApp extends StatelessWidget {
  const SidequestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sidequest',
      theme: AppTheme.light(),
      builder: (context, child) => PhoneColumn(child: child!),
      home: const AppShell(),
    );
  }
}
