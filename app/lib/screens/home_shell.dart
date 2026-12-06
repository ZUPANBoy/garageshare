import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/reminder_view_model.dart';
import 's02_home_screen.dart';
import 's03_garage_screen.dart';
import 's07_tasks_screen.dart';
import 's15_more_screen.dart';
import 's16_part_search_screen.dart';
import '../l10n/lang.dart';

/// Bottom navigation: Domov, Garaža, Opravila, Deli, Več.
/// Also runs the US-11 reminder check whenever the garage or the catalog changes.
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
  late final GarageViewModel _garage;
  late final CatalogViewModel _catalog;
  late final ReminderViewModel _reminders;

  @override
  void initState() {
    super.initState();
    _garage = context.read<GarageViewModel>()..addListener(_checkReminders);
    _catalog = context.read<CatalogViewModel>()..addListener(_checkReminders);
    _reminders = context.read<ReminderViewModel>();
  }

  void _checkReminders() {
    if (!_catalog.loaded || _garage.loading) return;
    _reminders.check(_garage.reminderItems(_catalog.tasksFor));
  }

  @override
  void dispose() {
    _garage.removeListener(_checkReminders);
    _catalog.removeListener(_checkReminders);
    super.dispose();
  }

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
        destinations: [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: tr('Domov', 'Home')),
          NavigationDestination(icon: Icon(Icons.garage_outlined), selectedIcon: Icon(Icons.garage), label: tr('Garaža', 'Garage')),
          NavigationDestination(icon: Icon(Icons.build_outlined), selectedIcon: Icon(Icons.build), label: tr('Opravila', 'Tasks')),
          NavigationDestination(icon: Icon(Icons.search), label: tr('Deli', 'Parts')),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: tr('Več', 'More')),
        ],
      ),
    );
  }
}
