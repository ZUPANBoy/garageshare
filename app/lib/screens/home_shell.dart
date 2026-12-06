import 'package:material_ui/material_ui.dart';

import 's02_home_screen.dart';
import 's03_garage_screen.dart';
import 's07_tasks_screen.dart';
import 's15_more_screen.dart';
import 's16_part_search_screen.dart';

/// Bottom navigation: Domov, Garaža, Opravila, Deli, Več.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Lets screens switch tabs (e.g. Domov -> Opravila).
  static void goToTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_HomeShellState>()?._select(index);

  static const tabHome = 0, tabGarage = 1, tabTasks = 2, tabParts = 3, tabMore = 4;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int i) => setState(() => _index = i);

  static const _pages = [
    HomeScreen(),
    GarageScreen(),
    TasksScreen(),
    PartSearchScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Domov'),
          NavigationDestination(icon: Icon(Icons.garage_outlined), selectedIcon: Icon(Icons.garage), label: 'Garaža'),
          NavigationDestination(icon: Icon(Icons.build_outlined), selectedIcon: Icon(Icons.build), label: 'Opravila'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Deli'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Več'),
        ],
      ),
    );
  }
}
