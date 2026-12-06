import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_view_model.dart';
import '../viewmodels/reminder_view_model.dart';
import '../viewmodels/theme_view_model.dart';
import 's11_workshops_screen.dart';
import 's13_my_orders_screen.dart';
import 's14_my_bookings_screen.dart';

/// S-15 Več: workshops, orders, bookings, reminders, profile and sign-out (US-01, US-06, US-11, US-12).
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthViewModel>();
    final reminders = context.watch<ReminderViewModel>();
    final theme = context.watch<ThemeViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Več')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(auth.email ?? ''),
            subtitle: const Text('Prijavljeni uporabnik'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.home_repair_service_outlined),
            title: const Text('Delavnice'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const WorkshopsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Moja naročila'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const MyOrdersScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.event_outlined),
            title: const Text('Moje rezervacije'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const MyBookingsScreen()),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Opomniki'),
            subtitle: Text(reminders.statusText),
            value: reminders.enabled,
            onChanged: reminders.setEnabled,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Videz'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Svetla')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Temna')),
                ],
                selected: {theme.mode},
                onSelectionChanged: (s) => theme.setMode(s.first),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Odjava'),
            onTap: auth.signOut,
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Katalog delov in delavnice so demo podatki, tržni oglasi so ocene modela amortizacije. '
              'Ocena vrednosti vozila je izračunana iz teh podatkov.',
            ),
          ),
        ],
      ),
    );
  }
}
