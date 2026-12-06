import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_view_model.dart';
import 's13_my_orders_screen.dart';

/// S-15 Več: links (orders), profile and sign-out (US-01).
/// Workshops, bookings and reminders (US-06, US-11) are Should stories and are added later.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthViewModel>();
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
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Moja naročila'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const MyOrdersScreen())),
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
              'Katalog delov, delavnice in tržni oglasi so demo podatki. '
              'Ocena vrednosti vozila je izračunana iz teh podatkov.',
            ),
          ),
        ],
      ),
    );
  }
}
