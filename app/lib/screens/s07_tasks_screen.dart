import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/service_due.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/states.dart';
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
      body = items.isEmpty
          ? const MessageView(icon: Icons.build_outlined, message: 'Za to vozilo ni opravil v katalogu')
          : ListView(
              children: [
                const Padding(padding: EdgeInsets.all(16), child: VehiclePicker()),
                for (final t in items)
                  Card(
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
                                  builder: (_) =>
                                      NewRecordScreen(vehicleId: vehicle.id, initialTaskId: t.task.id),
                                )),
                              ),
                            ),
                          ),
                      ],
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
