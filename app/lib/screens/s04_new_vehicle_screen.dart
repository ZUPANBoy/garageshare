import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/validation.dart';
import '../logic/vehicle_catalog.dart';
import '../models/vehicle.dart';
import '../repositories/vehicle_catalog_repository.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/write_result.dart';
import '../widgets/states.dart';
import '../widgets/suggest_field.dart';
import '../l10n/lang.dart';

/// S-04 Novo vozilo / Uredi vozilo (US-02). With [vehicle] the form edits that vehicle.
class NewVehicleScreen extends StatefulWidget {
  const NewVehicleScreen({super.key, this.vehicle});

  final Vehicle? vehicle;

  @override
  State<NewVehicleScreen> createState() => _NewVehicleScreenState();
}

class _NewVehicleScreenState extends State<NewVehicleScreen> {
  final _form = GlobalKey<FormState>();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _engine = TextEditingController();
  final _km = TextEditingController();
  final _price = TextEditingController();
  bool _saving = false;
  VehicleCatalog _catalog = VehicleCatalog.empty;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    if (v != null) {
      _make.text = v.make;
      _model.text = v.model;
      _year.text = '${v.year}';
      _engine.text = v.engine ?? '';
      _km.text = '${v.odometerKm}';
      _price.text = v.purchasePriceEur == null ? '' : v.purchasePriceEur!.toStringAsFixed(2).replaceAll('.', ',');
    }
    VehicleCatalogRepository().load().then((c) {
      if (mounted) setState(() => _catalog = c);
    });
  }

  /// Editing: the odometer may go down (typo), but not below the service log (US-02).
  int get _minKm {
    final v = widget.vehicle;
    return v == null ? 0 : context.read<GarageViewModel>().minOdometerOf(v);
  }

  void _onMakeSelected(MakeOption make) => setState(() {
    _model.clear();
    _engine.clear();
  });

  void _onModelSelected(ModelOption model) => setState(_engine.clear);

  /// Hint under "Letnik" when the year is outside the selected generation's production years.
  String? get _yearHint {
    final model = _catalog.model(_make.text, _model.text);
    final year = parseInt(_year.text);
    if (model == null || year == null || model.coversYear(year)) return null;
    return tr('${model.name} se je izdeloval ${model.years}', '${model.name} was made ${model.years}');
  }

  @override
  void dispose() {
    for (final c in [_make, _model, _year, _engine, _km, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final editing = widget.vehicle;
    final vehicle = Vehicle(
      id: editing?.id ?? '',
      make: _make.text.trim(),
      model: _model.text.trim(),
      year: parseInt(_year.text)!,
      engine: _engine.text.trim(),
      odometerKm: parseInt(_km.text)!,
      purchasePriceEur: parseDecimal(_price.text),
      createdAt: editing?.createdAt,
    );
    final garage = context.read<GarageViewModel>();
    final result = editing == null ? await garage.addVehicle(vehicle) : await garage.updateVehicle(vehicle);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    showSnack(
      context,
      result.outcome == WriteOutcome.queued
          ? tr('Vozilo shranjeno, sinhroniziralo se bo ob povezavi', 'Vehicle saved, it will sync when online')
          : editing == null
          ? tr('Vozilo dodano v garažo', 'Vehicle added to the garage')
          : tr('Vozilo shranjeno', 'Vehicle saved'),
    );
    Navigator.of(context).pop();
  }

  InputDecoration _dec(String label, {String? hint, String? suffix}) => InputDecoration(
    labelText: label,
    hintText: hint,
    suffixText: suffix,
    border: const OutlineInputBorder(),
  );

  @override
  Widget build(BuildContext context) {
    final year = DateTime.now().year;
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(title: Text(widget.vehicle == null ? tr('Novo vozilo', 'New vehicle') : tr('Uredi vozilo', 'Edit vehicle'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SuggestField<MakeOption>(
              controller: _make,
              label: tr('Znamka', 'Make'),
              hint: tr('Izberite ali vpišite, npr. VW', 'Pick or type, e.g. VW'),
              options: _catalog.makesMatching,
              display: (m) => m.name,
              onSelected: _onMakeSelected,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              validator: validateMake,
            ),
            gap,
            SuggestField<ModelOption>(
              controller: _model,
              label: 'Model',
              hint: tr('npr. Golf IV', 'e.g. Golf IV'),
              options: (q) => _catalog.modelsMatching(_make.text, q),
              display: (m) => m.name,
              subtitle: (m) => m.years,
              onSelected: _onModelSelected,
              onChanged: (_) => setState(() {}),
              validator: validateModel,
            ),
            gap,
            TextFormField(
              controller: _year,
              decoration: _dec(tr('Letnik', 'Year')).copyWith(helperText: _yearHint),
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              validator: (v) => validateYear(v, currentYear: year),
            ),
            gap,
            SuggestField<EngineOption>(
              controller: _engine,
              label: tr('Motor (neobvezno)', 'Engine (optional)'),
              hint: tr('npr. 1.9 TDI 66 kW (90 KM)', 'e.g. 1.9 TDI 66 kW (90 KM)'),
              options: (q) => _catalog.enginesMatching(_make.text, _model.text, q),
              display: (e) => e.label,
              subtitle: (e) => e.fuelLabel,
              validator: validateEngine,
            ),
            gap,
            TextFormField(
              controller: _km,
              decoration: _dec(tr('Stanje kilometrov', 'Odometer'), suffix: 'km'),
              keyboardType: TextInputType.number,
              // Editing may fix a typo, but not go below what the service log already reached.
              validator: (v) => validateKm(v) ?? validateKmNotBelow(v, _minKm),
            ),
            gap,
            TextFormField(
              controller: _price,
              decoration: _dec(tr('Nakupna cena (neobvezno)', 'Purchase price (optional)'), suffix: '€'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              validator: validateOptionalMoney,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saving ? null : _save, child: Text(tr('Shrani', 'Save'))),
          ],
        ),
      ),
    );
  }
}
