import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/validation.dart';
import '../models/vehicle.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/write_result.dart';
import '../widgets/states.dart';

/// S-04 Novo vozilo (US-02).
class NewVehicleScreen extends StatefulWidget {
  const NewVehicleScreen({super.key});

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
    final vehicle = Vehicle(
      id: '',
      make: _make.text.trim(),
      model: _model.text.trim(),
      year: parseInt(_year.text)!,
      engine: _engine.text.trim(),
      odometerKm: parseInt(_km.text)!,
      purchasePriceEur: parseDecimal(_price.text),
    );
    final result = await context.read<GarageViewModel>().addVehicle(vehicle);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    showSnack(
      context,
      result.outcome == WriteOutcome.queued
          ? 'Vozilo shranjeno, sinhroniziralo se bo ob povezavi'
          : 'Vozilo dodano v garažo',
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
      appBar: AppBar(title: const Text('Novo vozilo')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _make,
              decoration: _dec('Znamka', hint: 'npr. VW'),
              textCapitalization: TextCapitalization.words,
              validator: validateMake,
            ),
            gap,
            TextFormField(
              controller: _model,
              decoration: _dec('Model', hint: 'npr. Golf IV'),
              validator: validateModel,
            ),
            gap,
            TextFormField(
              controller: _year,
              decoration: _dec('Letnik'),
              keyboardType: TextInputType.number,
              validator: (v) => validateYear(v, currentYear: year),
            ),
            gap,
            TextFormField(
              controller: _engine,
              decoration: _dec('Motor (neobvezno)', hint: 'npr. 1.9 TDI'),
              validator: validateEngine,
            ),
            gap,
            TextFormField(
              controller: _km,
              decoration: _dec('Stanje kilometrov', suffix: 'km'),
              keyboardType: TextInputType.number,
              validator: validateKm,
            ),
            gap,
            TextFormField(
              controller: _price,
              decoration: _dec('Nakupna cena (neobvezno)', suffix: '€'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              validator: validateOptionalMoney,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saving ? null : _save, child: const Text('Shrani')),
          ],
        ),
      ),
    );
  }
}
