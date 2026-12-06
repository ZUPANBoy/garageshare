import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_view_model.dart';
import '../viewmodels/language_view_model.dart';
import '../viewmodels/reminder_view_model.dart';
import '../viewmodels/theme_view_model.dart';
import 's11_workshops_screen.dart';
import 's13_my_orders_screen.dart';
import 's14_my_bookings_screen.dart';
import '../l10n/lang.dart';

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
    final language = context.watch<LanguageViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Več', 'More'))),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(auth.email ?? ''),
            subtitle: Text(tr('Prijavljeni uporabnik', 'Signed-in user')),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.home_repair_service_outlined),
            title: Text(tr('Delavnice', 'Workshops')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const WorkshopsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(tr('Moja naročila', 'My orders')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const MyOrdersScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.event_outlined),
            title: Text(tr('Moje rezervacije', 'My bookings')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const MyBookingsScreen()),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(tr('Opomniki', 'Reminders')),
            subtitle: Text(reminders.statusText),
            value: reminders.enabled,
            onChanged: reminders.setEnabled,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(tr('Jezik', 'Language')),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<AppLanguage>(
                // Each language is named in its own language.
                segments: const [
                  ButtonSegment(value: AppLanguage.en, label: Text('English')),
                  ButtonSegment(value: AppLanguage.sl, label: Text('Slovenščina')),
                ],
                selected: {language.language},
                onSelectionChanged: (s) => language.setLanguage(s.first),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: Text(tr('Videz', 'Appearance')),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(value: ThemeMode.system, label: Text(tr('Sistem', 'System'))),
                  ButtonSegment(value: ThemeMode.light, label: Text(tr('Svetla', 'Light'))),
                  ButtonSegment(value: ThemeMode.dark, label: Text(tr('Temna', 'Dark'))),
                ],
                selected: {theme.mode},
                onSelectionChanged: (s) => theme.setMode(s.first),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(tr('Odjava', 'Sign out')),
            onTap: auth.signOut,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              tr(
                'Katalog delov in delavnice so demo podatki, tržni oglasi so ocene modela amortizacije. '
                    'Ocena vrednosti vozila je izračunana iz teh podatkov.',
                'The parts catalog and workshops are demo data, market listings are depreciation model estimates. '
                    'The vehicle value estimate is calculated from this data.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
