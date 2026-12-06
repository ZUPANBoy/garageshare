import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/service_due.dart';
import '../models/vehicle.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/reminder_view_model.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 'home_shell.dart';
import 's04_new_vehicle_screen.dart';
import 's05_service_log_screen.dart';
import 's08_task_detail_screen.dart';
import 's17_vehicle_value_screen.dart';

/// S-02 Domov: selected vehicle, km, top 3 recommendations, value and invested.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final vehicle = garage.selectedVehicle;
    return Scaffold(
      appBar: AppBar(title: const Text('Domov'), actions: const [CartButton()]),
      body: garage.loading
          ? const LoadingView()
          : garage.error != null
          ? ErrorView(message: garage.error!)
          : vehicle == null
          ? MessageView(
              icon: Icons.garage_outlined,
              message: 'V garaži še ni vozil',
              action: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Dodaj vozilo'),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const NewVehicleScreen())),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const _ReminderBanner(),
                const VehiclePicker(),
                const SizedBox(height: 12),
                _OdometerCard(vehicle),
                const SizedBox(height: 12),
                _RecommendationsCard(vehicle),
                const SizedBox(height: 12),
                _ValueCard(vehicle),
              ],
            ),
    );
  }
}

class _OdometerCard extends StatelessWidget {
  const _OdometerCard(this.vehicle);
  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.speed),
      title: Text(km(vehicle.odometerKm)),
      subtitle: const Text('Stanje kilometrov'),
      trailing: TextButton(
        child: const Text('Servisni dnevnik'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ServiceLogScreen(vehicleId: vehicle.id)),
        ),
      ),
    ),
  );
}

class _RecommendationsCard extends StatelessWidget {
  const _RecommendationsCard(this.vehicle);
  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogViewModel>();
    final garage = context.watch<GarageViewModel>();
    final top = garage
        .dueTasks(vehicle, catalog.tasksFor(vehicle))
        .where((t) => t.due.status != DueStatus.noData)
        .take(3)
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text('Kaj zamenjati naslednje', style: Theme.of(context).textTheme.titleMedium),
              trailing: TextButton(
                child: const Text('Vsa opravila'),
                onPressed: () => HomeShell.goToTab(context, HomeShell.tabTasks),
              ),
            ),
            if (catalog.loading)
              const Padding(padding: EdgeInsets.all(16), child: LoadingView())
            else if (catalog.error != null)
              ListTile(title: Text(catalog.error!))
            else if (top.isEmpty)
              const ListTile(title: Text('Ni podatkov o servisih. Dodajte zapise v servisni dnevnik.'))
            else
              for (final t in top)
                ListTile(
                  title: Text(t.task.name),
                  subtitle: Text(dueReason(t.due)),
                  trailing: DueChip(t.due.status),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => TaskDetailScreen(taskId: t.task.id),
                  )),
                ),
          ],
        ),
      ),
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard(this.vehicle);
  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogViewModel>();
    final garage = context.watch<GarageViewModel>();
    final valuation = catalog.valuationFor(vehicle);
    final invested = garage.investedIn(vehicle);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.euro),
        title: Text(
          valuation != null
              ? 'Ocena: ${eur(valuation.value)}'
              : catalog.valuationLoading(vehicle)
              ? 'Ocena: nalagam …'
              : 'Ocena ni na voljo',
        ),
        subtitle: Text('Vloženo: ${eur(invested)}'
            '${valuation == null ? '' : '\nRazlika: ${eur(valuation.value - invested)}'}'),
        isThreeLine: valuation != null,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => VehicleValueScreen(vehicleId: vehicle.id)),
        ),
      ),
    );
  }
}

/// US-11: reminders shown in the app when notifications are not allowed.
class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner();

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderViewModel>();
    if (reminders.inApp.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.tertiaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Opomnik'),
            trailing: IconButton(
              tooltip: 'Zapri opomnik',
              icon: const Icon(Icons.close),
              onPressed: reminders.dismissInApp,
            ),
          ),
          for (final r in reminders.inApp)
            ListTile(
              dense: true,
              title: Text(r.title),
              trailing: DueChip(r.status),
            ),
        ],
      ),
    );
  }
}
