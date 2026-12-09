import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/catalog.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's06_new_record_screen.dart';
import '../logic/service_due.dart';
import '../l10n/lang.dart';

/// S-08 Podrobnosti opravila: steps, tools, compatible parts with offers (US-04, US-05, US-07).
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context) {
    final task = context.watch<CatalogViewModel>().taskById(taskId);
    if (task == null) {
      return Scaffold(appBar: AppBar(), body: ErrorView(message: tr('Opravilo ne obstaja', 'The task does not exist')));
    }
    return Scaffold(
      appBar: AppBar(title: Text(task.name), actions: const [CartButton()]),
      body: TaskDetailBody(task: task),
    );
  }
}

/// The content of S-08, also shown under the dropdown of S-18. [header] goes first.
class TaskDetailBody extends StatelessWidget {
  const TaskDetailBody({super.key, required this.task, this.header});
  final ServiceTask task;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogViewModel>();
    final garage = context.watch<GarageViewModel>();
    final vehicle = garage.selectedVehicle;
    final groups = catalog.offersForTask(task, vehicle);
    final due = vehicle == null || !task.maintenance ? null : garage.dueTasks(vehicle, [task]).first;
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ?header,
        if (task.description.isNotEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(task.description)),
        if (due != null && vehicle != null)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: ListTile(
              title: Text(dueReason(due.due)),
              subtitle: Text(due.lastRecord == null
                  ? vehicle.label
                  : tr('Zadnji servis: ${date(due.lastRecord!.date)}, ${km(due.lastRecord!.odometerKm)}', 'Last service: ${date(due.lastRecord!.date)}, ${km(due.lastRecord!.odometerKm)}')),
              trailing: DueChip(due.due.status),
            ),
          ),
        if (vehicle != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(task.maintenance
                  ? tr('Dodaj zadnji servis', 'Add last service')
                  : tr('Zapiši v servisni dnevnik', 'Add to service log')),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => NewRecordScreen(vehicleId: vehicle.id, initialTaskId: task.id),
              )),
            ),
          ),
        _Section(tr('Koraki', 'Steps')),
        for (var i = 0; i < task.steps.length; i++)
          ListTile(
            leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: text.labelMedium)),
            title: Text(task.steps[i]),
          ),
        _Section(tr('Orodje', 'Tools')),
        for (final t in task.tools)
          ListTile(leading: const Icon(Icons.handyman_outlined), title: Text(t), dense: true),
        _Section(tr('Deli', 'Parts')),
        if (groups.isEmpty)
          ListTile(title: Text(tr('Za vaše vozilo ni združljivih delov', 'No compatible parts for your vehicle')))
        else
          for (final offers in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(offers.first.part.name, style: text.titleSmall),
            ),
            for (final o in offers) OfferTile(o, showName: false),
          ],
      ],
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
