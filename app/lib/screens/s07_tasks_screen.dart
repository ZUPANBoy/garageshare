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
      body = const MessageView(icon: Icons.garage_outlined, message: 'Najprej dodajte vozilo v garažo');
    } else {
      final items = garage.dueTasks(vehicle, catalog.tasksFor(vehicle));
      final small = [for (final t in items) if (!t.task.big) t];
      final big = [for (final t in items) if (t.task.big) t];
      final needsEngine = catalog.hasEngineTasks(vehicle);
      body = items.isEmpty
          ? const MessageView(icon: Icons.build_outlined, message: 'Za to vozilo ni opravil v katalogu')
          : ListView(
              children: [
                const Padding(padding: EdgeInsets.all(16), child: VehiclePicker()),
                if (small.isNotEmpty) const _SectionTitle('Mali servis'),
                for (final t in small) _TaskCard(item: t, vehicleId: vehicle.id),
                if (big.isNotEmpty || needsEngine) const _SectionTitle('Veliki servis'),
                for (final t in big) _TaskCard(item: t, vehicleId: vehicle.id),
                if (needsEngine)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('Vnesite motor vozila'),
                      subtitle: const Text('Veliki servisi (npr. zobati jermen, sklopka) so odvisni od motorja.'),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => NewVehicleScreen(vehicle: vehicle),
                      )),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Opravila'), actions: const [CartButton()]),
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
                  label: const Text('Dodaj zadnji servis'),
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
