import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/service_due.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/states.dart';
import 's04_new_vehicle_screen.dart';
import 's06_new_record_screen.dart';
import 's08_task_detail_screen.dart';
import '../l10n/lang.dart';

/// S-07 Opravila: compatible tasks sorted by urgency with state and reason (US-07).
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final catalog = context.watch<CatalogViewModel>();
    final vehicle = garage.selectedVehicle;

    Widget body;
    if (garage.loading || catalog.loading) {
      body = const LoadingView();
    } else if (catalog.error != null) {
      body = ErrorView(message: catalog.error!, onRetry: () => catalog.load(force: true));
    } else if (vehicle == null) {
      body = MessageView(icon: Icons.garage_outlined, message: tr('Najprej dodajte vozilo v garažo', 'Add a vehicle to the garage first'));
    } else {
      final items = garage.dueTasks(vehicle, catalog.tasksFor(vehicle));
      final small = [for (final t in items) if (!t.task.big) t];
      final big = [for (final t in items) if (t.task.big) t];
      final needsEngine = catalog.hasEngineTasks(vehicle);
      final upgrades = catalog.upgradesFor(vehicle);
      body = items.isEmpty && upgrades.isEmpty
          ? MessageView(icon: Icons.build_outlined, message: tr('Za to vozilo ni opravil v katalogu', 'No tasks in the catalog for this vehicle'))
          : ListView(
              children: [
                const Padding(padding: EdgeInsets.all(16), child: VehiclePicker()),
                if (small.isNotEmpty) _SectionTitle(tr('Mali servis', 'Small service')),
                for (final t in small) _TaskCard(item: t, vehicleId: vehicle.id),
                if (big.isNotEmpty || needsEngine) _SectionTitle(tr('Veliki servis', 'Major service')),
                for (final t in big) _TaskCard(item: t, vehicleId: vehicle.id),
                if (needsEngine)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(tr('Vnesite motor vozila', 'Enter the vehicle\'s engine')),
                      subtitle: Text(tr('Veliki servisi (npr. zobati jermen, sklopka) so odvisni od motorja.', 'Major services (e.g. timing belt, clutch) depend on the engine.')),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => NewVehicleScreen(vehicle: vehicle),
                      )),
                    ),
                  ),
                if (upgrades.isNotEmpty) _SectionTitle(tr('Udobje in videz', 'Comfort & looks')),
                for (final u in upgrades)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.auto_awesome_outlined),
                      title: Text(u.name),
                      subtitle: Text(u.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => TaskDetailScreen(taskId: u.id),
                      )),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            );
    }
    return Scaffold(
      appBar: AppBar(title: Text(tr('Opravila', 'Tasks')), actions: const [CartButton()]),
      body: body,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.item, required this.vehicleId});
  final TaskDue item;
  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final t = item;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(t.task.name),
            subtitle: Text(dueReason(t.due)),
            trailing: DueChip(t.due.status),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => TaskDetailScreen(taskId: t.task.id),
            )),
          ),
          if (t.due.status == DueStatus.noData)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 4),
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(tr('Dodaj zadnji servis', 'Add last service')),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => NewRecordScreen(vehicleId: vehicleId, initialTaskId: t.task.id),
                  )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
