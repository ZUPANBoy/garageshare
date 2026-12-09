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
import '../l10n/lang.dart';

/// S-02 Domov: selected vehicle, km, top 3 recommendations, value and invested.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final vehicle = garage.selectedVehicle;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Domov', 'Home')), actions: const [CartButton()]),
      body: garage.loading
          ? const LoadingView()
          : garage.error != null
          ? ErrorView(message: garage.error!)
          : vehicle == null
          ? MessageView(
              icon: Icons.garage_outlined,
              message: tr('V garaži še ni vozil', 'No vehicles in the garage yet'),
              action: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: Text(tr('Dodaj vozilo', 'Add vehicle')),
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
      subtitle: Text(tr('Stanje kilometrov', 'Odometer')),
      trailing: TextButton(
        child: Text(tr('Servisni dnevnik', 'Service log')),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ServiceLogScreen(vehicleId: vehicle.id)),
        ),
      ),
    ),
  );
}

/// Top 3 tasks with data; "Pokaži vse" lists every task sorted by urgency (US-07).
class _RecommendationsCard extends StatefulWidget {
  const _RecommendationsCard(this.vehicle);
  final Vehicle vehicle;

  @override
  State<_RecommendationsCard> createState() => _RecommendationsCardState();
}

class _RecommendationsCardState extends State<_RecommendationsCard> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogViewModel>();
    final garage = context.watch<GarageViewModel>();
    final items = garage.dueTasks(widget.vehicle, catalog.tasksFor(widget.vehicle));
    final top = _all ? items : items.where((t) => t.due.status != DueStatus.noData).take(3).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text(tr('Kaj zamenjati naslednje', 'What to replace next'), style: Theme.of(context).textTheme.titleMedium),
              trailing: TextButton(
                child: Text(tr('Vsa opravila', 'All tasks')),
                onPressed: () => HomeShell.goToTab(context, HomeShell.tabTasks),
              ),
            ),
            if (catalog.loading)
              const Padding(padding: EdgeInsets.all(16), child: LoadingView())
            else if (catalog.error != null)
              ListTile(title: Text(catalog.error!))
            else if (top.isEmpty)
              ListTile(title: Text(tr('Ni podatkov o servisih. Dodajte zapise v servisni dnevnik.', 'No service data. Add records to the service log.')))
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
            if (!catalog.loading && catalog.error == null && items.length > 3)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _all = !_all),
                  child: Text(_all ? tr('Pokaži manj', 'Show less') : tr('Pokaži vse (${items.length})', 'Show all (${items.length})')),
                ),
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
              ? tr('Ocena: ${eur(valuation.value)}', 'Estimate: ${eur(valuation.value)}')
              : catalog.valuationLoading(vehicle)
              ? tr('Ocena: nalagam …', 'Estimate: loading …')
              : tr('Ocena ni na voljo', 'No estimate available'),
        ),
        subtitle: Text(
          tr('Vloženo: ${eur(invested)}', 'Invested: ${eur(invested)}') +
              (valuation == null
                  ? ''
                  : tr('\nRazlika: ${eur(valuation.value - invested)}', '\nDifference: ${eur(valuation.value - invested)}')),
        ),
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
            title: Text(tr('Opomnik', 'Reminder')),
            trailing: IconButton(
              tooltip: tr('Zapri opomnik', 'Close reminder'),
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
