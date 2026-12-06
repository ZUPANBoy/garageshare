import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/service_due.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's06_new_record_screen.dart';

/// S-08 Podrobnosti opravila: steps, tools, compatible parts with offers (US-04, US-05, US-07).
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogViewModel>();
    final garage = context.watch<GarageViewModel>();
    final task = catalog.taskById(taskId);
    final vehicle = garage.selectedVehicle;
    if (task == null) {
      return Scaffold(appBar: AppBar(), body: const ErrorView(message: 'Opravilo ne obstaja'));
    }
    final groups = catalog.offersForTask(task, vehicle);
    final due = vehicle == null
        ? null
        : garage.dueTasks(vehicle, [task]).first;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(task.name), actions: const [CartButton()]),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (task.description.isNotEmpty)
            Padding(padding: const EdgeInsets.all(16), child: Text(task.description)),
          if (due != null && vehicle != null)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: ListTile(
                title: Text(dueReason(due.due)),
                subtitle: Text(due.lastRecord == null
                    ? vehicle.label
                    : 'Zadnji servis: ${date(due.lastRecord!.date)}, ${km(due.lastRecord!.odometerKm)}'),
                trailing: DueChip(due.due.status),
              ),
            ),
          if (vehicle != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Dodaj zadnji servis'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => NewRecordScreen(vehicleId: vehicle.id, initialTaskId: task.id),
                )),
              ),
            ),
          _Section('Koraki'),
          for (var i = 0; i < task.steps.length; i++)
            ListTile(
              leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: text.labelMedium)),
              title: Text(task.steps[i]),
            ),
          _Section('Orodje'),
          for (final t in task.tools)
            ListTile(leading: const Icon(Icons.handyman_outlined), title: Text(t), dense: true),
          _Section('Deli'),
          if (groups.isEmpty)
            const ListTile(title: Text('Za vaše vozilo ni združljivih delov'))
          else
            for (final offers in groups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(offers.first.part.name, style: text.titleSmall),
              ),
              for (final o in offers) OfferTile(o, showName: false),
            ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}
