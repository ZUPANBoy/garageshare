import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/catalog.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's04_new_vehicle_screen.dart';
import 's08_task_detail_screen.dart';
import 's18_task_group_screen.dart';
import '../l10n/lang.dart';

/// S-07 Opravila: small and big service tasks with their interval (no due state, that is on Domov),
/// then one card each for "Drugo" and "Udobje in videz" that opens S-18 (US-04, US-07).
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
      final tasks = catalog.tasksFor(vehicle);
      final small = [for (final t in tasks) if (!t.big) t];
      final big = [for (final t in tasks) if (t.big) t];
      final needsEngine = catalog.hasEngineTasks(vehicle);
      final others = catalog.tasksOfKind(TaskKind.other, vehicle);
      final upgrades = catalog.tasksOfKind(TaskKind.upgrade, vehicle);
      body = tasks.isEmpty && others.isEmpty && upgrades.isEmpty
          ? MessageView(icon: Icons.build_outlined, message: tr('Za to vozilo ni opravil v katalogu', 'No tasks in the catalog for this vehicle'))
          : ListView(
              children: [
                const Padding(padding: EdgeInsets.all(16), child: VehiclePicker()),
                if (small.isNotEmpty) _SectionTitle(tr('Mali servis', 'Small service')),
                for (final t in small) _TaskCard(t),
                if (big.isNotEmpty || needsEngine) _SectionTitle(tr('Veliki servis', 'Major service')),
                for (final t in big) _TaskCard(t),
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
                if (others.isNotEmpty || upgrades.isNotEmpty) const SizedBox(height: 12),
                if (others.isNotEmpty) _GroupCard(TaskKind.other, Icons.build_circle_outlined, others),
                if (upgrades.isNotEmpty) _GroupCard(TaskKind.upgrade, Icons.auto_awesome_outlined, upgrades),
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
  const _TaskCard(this.task);
  final ServiceTask task;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: ListTile(
      title: Text(task.name),
      subtitle: Text(intervalText(task.intervalKm, task.intervalMonths)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TaskDetailScreen(taskId: task.id),
      )),
    ),
  );
}

/// One card for a whole group (S-18 lists its tasks in a dropdown).
class _GroupCard extends StatelessWidget {
  const _GroupCard(this.kind, this.icon, this.tasks);
  final TaskKind kind;
  final IconData icon;
  final List<ServiceTask> tasks;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: ListTile(
      leading: Icon(icon),
      title: Text(TaskGroupScreen.titleOf(kind)),
      subtitle: Text(
        '${tasks.take(3).map((t) => t.name).join(', ')}${tasks.length > 3 ? ' …' : ''}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TaskGroupScreen(kind: kind),
      )),
    ),
  );
}
