import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/validation.dart';
import '../models/catalog.dart';
import '../models/service_record.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/write_result.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import '../l10n/lang.dart';

const _otherTask = '__other__';

/// S-06 Nov zapis / Uredi zapis: task, date (also past), km, cost, note (US-03).
/// With [record] the form edits that record and offers "Izbriši".
class NewRecordScreen extends StatefulWidget {
  const NewRecordScreen({super.key, required this.vehicleId, this.initialTaskId, this.record});
  final String vehicleId;
  final String? initialTaskId;
  final ServiceRecord? record;

  @override
  State<NewRecordScreen> createState() => _NewRecordScreenState();
}

class _NewRecordScreenState extends State<NewRecordScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _km = TextEditingController();
  final _cost = TextEditingController();
  final _note = TextEditingController();
  late String _taskId = widget.record?.taskId ?? widget.initialTaskId ?? _otherTask;
  late DateTime _date = widget.record?.date ?? DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    if (r != null) {
      _title.text = r.title;
      _km.text = '${r.odometerKm}';
      _cost.text = r.costEur == null ? '' : r.costEur!.toStringAsFixed(2).replaceAll('.', ',');
      _note.text = r.note ?? '';
      return;
    }
    final v = context.read<GarageViewModel>().vehicleById(widget.vehicleId);
    if (v != null) _km.text = '${v.odometerKm}';
  }

  @override
  void dispose() {
    for (final c in [_title, _km, _cost, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    // The picker allows future dates so that the validation message from the spec can be shown.
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: tr('Datum servisa', 'Service date'),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _form.currentState?.validate();
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final garage = context.read<GarageViewModel>();
    final vehicle = garage.vehicleById(widget.vehicleId);
    if (vehicle == null) return;
    final task = context.read<CatalogViewModel>().taskById(_taskId);
    final editing = widget.record;
    final record = ServiceRecord(
      id: editing?.id ?? '',
      taskId: task?.id,
      title: task?.name ?? _title.text.trim(),
      date: DateTime(_date.year, _date.month, _date.day, 12),
      odometerKm: parseInt(_km.text)!,
      costEur: parseDecimal(_cost.text),
      note: _note.text.trim(),
    );
    setState(() => _saving = true);
    final result = editing == null
        ? await garage.addService(vehicle, record)
        : await garage.updateService(vehicle, record);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    showSnack(
      context,
      result.outcome == WriteOutcome.queued
          ? tr('Zapis shranjen, sinhroniziral se bo ob povezavi', 'Record saved, it will sync when online')
          : tr('Zapis shranjen', 'Record saved'),
    );
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final garage = context.read<GarageViewModel>();
    final vehicle = garage.vehicleById(widget.vehicleId);
    final record = widget.record;
    if (vehicle == null || record == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Izbriši zapis?', 'Delete the record?')),
        content: Text(tr(
          '»${record.title}« bo izbrisan iz dnevnika. Stanje kilometrov vozila ostane enako.',
          '"${record.title}" will be removed from the log. The vehicle odometer stays the same.',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('Ne', 'No'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(tr('Izbriši', 'Delete'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    final result = await garage.deleteService(vehicle, record);
    if (!mounted) return;
    setState(() => _saving = false);
    showSnack(context, result.message ?? tr('Zapis izbrisan', 'Record deleted'));
    if (result.ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final catalog = context.watch<CatalogViewModel>();
    final vehicle = garage.vehicleById(widget.vehicleId);
    final tasks = [
      ...catalog.tasksFor(vehicle),
      ...catalog.tasksOfKind(TaskKind.other, vehicle),
      ...catalog.tasksOfKind(TaskKind.upgrade, vehicle),
    ];
    final taskIds = tasks.map((t) => t.id).toSet();
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.record == null ? tr('Nov zapis', 'New record') : tr('Uredi zapis', 'Edit record')),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: taskIds.contains(_taskId) ? _taskId : _otherTask,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Opravilo', 'Task'), border: OutlineInputBorder()),
              items: [
                for (final t in tasks) DropdownMenuItem(value: t.id, child: Text(t.name)),
                DropdownMenuItem(value: _otherTask, child: Text(tr('Drugo (prosti vnos)', 'Other (free text)'))),
              ],
              onChanged: (v) => setState(() => _taskId = v ?? _otherTask),
            ),
            if (_taskId == _otherTask) ...[
              gap,
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: tr('Naziv opravila', 'Task name'), border: OutlineInputBorder()),
                validator: (v) => validateRequiredText(v, emptyMessage: tr('Vnesite naziv opravila', 'Enter the task name'), maxLength: 80),
              ),
            ],
            gap,
            FormField<DateTime>(
              validator: (_) => validateServiceDate(_date, today: DateTime.now()),
              builder: (state) => InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: tr('Datum', 'Date'),
                    border: const OutlineInputBorder(),
                    errorText: state.errorText,
                    suffixIcon: const Icon(Icons.calendar_today),
                  ),
                  child: Text(date(_date)),
                ),
              ),
            ),
            gap,
            TextFormField(
              controller: _km,
              decoration: InputDecoration(
                labelText: tr('Stanje kilometrov', 'Odometer'),
                suffixText: 'km',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: validateKm,
            ),
            gap,
            TextFormField(
              controller: _cost,
              decoration: InputDecoration(
                labelText: tr('Strošek (neobvezno)', 'Cost (optional)'),
                suffixText: '€',
                helperText: tr('Delov, naročenih v aplikaciji, ne vpisujte (štejejo se prek naročil).', 'Do not enter parts ordered in the app (they are counted through orders).'),
                helperMaxLines: 2,
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              validator: validateOptionalMoney,
            ),
            gap,
            TextFormField(
              controller: _note,
              decoration: InputDecoration(labelText: tr('Opomba (neobvezno)', 'Note (optional)'), border: OutlineInputBorder()),
              maxLines: 3,
              maxLength: 500,
              validator: validateNote,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _saving ? null : _save, child: Text(tr('Shrani', 'Save'))),
            if (widget.record != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(tr('Izbriši', 'Delete')),
                onPressed: _saving ? null : _delete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
