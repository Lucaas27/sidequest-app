import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../discover/presentation/discover_screen.dart';
import 'tab_placeholder.dart';

/// Root shell with three tabs. Discover is the launch tab and is real;
/// the other tabs are placeholders for now.
///
/// [IndexedStack] keeps every tab mounted, so each tab keeps its state
/// when the user switches away and back.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<_ShellTab> _tabs = [
    _ShellTab(label: 'Discover', icon: LucideIcons.compass),
    _ShellTab(label: 'Saved', icon: LucideIcons.bookmark),
    _ShellTab(label: 'Log', icon: LucideIcons.scroll),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          const DiscoverScreen(),
          for (final tab in _tabs.skip(1)) TabPlaceholder(title: tab.label),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        backgroundColor: AppColors.paper,
        indicatorColor: AppColors.cobalt,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.icon, color: AppColors.surface),
              label: tab.label,
            ),
        ],
      ),
    );
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }
}

class _ShellTab {
  const _ShellTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
