import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/catalog.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/states.dart';
import 's08_task_detail_screen.dart';
import '../l10n/lang.dart';

/// S-18 Drugo / Udobje in videz: one group of tasks without an interval, chosen from a dropdown;
/// the chosen task is shown like S-08 (US-04).
class TaskGroupScreen extends StatefulWidget {
  const TaskGroupScreen({super.key, required this.kind});
  final TaskKind kind;

  static String titleOf(TaskKind kind) =>
      kind == TaskKind.upgrade ? tr('Udobje in videz', 'Comfort & looks') : tr('Drugo', 'Others');

  @override
  State<TaskGroupScreen> createState() => _TaskGroupScreenState();
}

class _TaskGroupScreenState extends State<TaskGroupScreen> {
  String? _taskId;

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<GarageViewModel>().selectedVehicle;
    final tasks = context.watch<CatalogViewModel>().tasksOfKind(widget.kind, vehicle);
    final selected = tasks.where((t) => t.id == _taskId).firstOrNull;
    final picker = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: DropdownButtonFormField<String>(
        initialValue: selected?.id,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr('Opravilo', 'Task'), border: const OutlineInputBorder()),
        hint: Text(tr('Izberite opravilo', 'Choose a task')),
        items: [for (final t in tasks) DropdownMenuItem(value: t.id, child: Text(t.name))],
        onChanged: (id) => setState(() => _taskId = id),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(TaskGroupScreen.titleOf(widget.kind)), actions: const [CartButton()]),
      body: tasks.isEmpty
          ? MessageView(icon: Icons.build_outlined, message: tr('Za to vozilo ni opravil v katalogu', 'No tasks in the catalog for this vehicle'))
          : selected == null
          ? ListView(children: [picker])
          : TaskDetailBody(task: selected, header: picker),
    );
  }
}
