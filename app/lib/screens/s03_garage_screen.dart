import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/investment.dart';
import '../models/vehicle.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's04_new_vehicle_screen.dart';
import 's05_service_log_screen.dart';
import 's17_vehicle_value_screen.dart';
import '../l10n/lang.dart';

/// S-03 Garaža: vehicles with estimate and invested money, garage totals (US-02, US-10).
class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key});

  void _addVehicle(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewVehicleScreen()));

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final catalog = context.watch<CatalogViewModel>();
    final totals = garage.garageTotals((v) => catalog.valuationFor(v)?.value);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Garaža', 'Garage'))),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(tr('Dodaj vozilo', 'Add vehicle')),
        onPressed: () => _addVehicle(context),
      ),
      body: garage.loading
          ? const LoadingView()
          : garage.error != null
          ? ErrorView(message: garage.error!)
          : garage.vehicles.isEmpty
          ? MessageView(icon: Icons.garage_outlined, message: tr('V garaži še ni vozil', 'No vehicles in the garage yet'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                _TotalsCard(totals),
                const SizedBox(height: 8),
                for (final v in garage.vehicles) _VehicleCard(v),
              ],
            ),
    );
  }
}

String unvaluedText(int n) {
  final r = n % 100;
  final word = r == 1
      ? 'vozilo'
      : r == 2
      ? 'vozili'
      : (r == 3 || r == 4)
      ? 'vozila'
      : 'vozil';
  return tr('$n $word brez ocene', n == 1 ? '1 vehicle without an estimate' : '$n vehicles without an estimate');
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard(this.t);
  final GarageTotals t;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Text(value, style: style.titleMedium),
        ],
      ),
    );
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('Skupaj za garažo', 'Garage total'), style: style.titleMedium),
            const SizedBox(height: 8),
            row(tr('Skupna vrednost (ocena)', 'Total value (estimate)'), eur(t.garageValue)),
            row(tr('Skupaj vloženo', 'Total invested'), eur(t.garageInvested)),
            row(tr('Razlika', 'Difference'), eur(t.difference)),
            if (t.unvalued > 0) ...[
              const SizedBox(height: 4),
              Text(unvaluedText(t.unvalued), style: style.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard(this.v);
  final Vehicle v;

  Future<void> _delete(BuildContext context) async {
    final garage = context.read<GarageViewModel>();
    // The card disappears with the vehicle, so keep the messenger of the screen.
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Izbriši vozilo?', 'Delete the vehicle?')),
        content: Text(tr(
          '${v.label} in njegov servisni dnevnik bosta izbrisana. Naročila ostanejo v »Mojih naročilih«.',
          '${v.label} and its service log will be deleted. Orders stay in "My orders".',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('Ne', 'No'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(tr('Izbriši', 'Delete'))),
        ],
      ),
    );
    if (ok != true) return;
    final result = await garage.deleteVehicle(v);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message ?? tr('Vozilo izbrisano', 'Vehicle deleted'))));
  }

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final valuation = context.watch<CatalogViewModel>().valuationFor(v);
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.directions_car),
            title: Text('${v.label} (${v.year})'),
            subtitle: Text([
              if ((v.engine ?? '').isNotEmpty) v.engine!,
              km(v.odometerKm),
              valuation != null
                  ? tr('Ocena: ${eur(valuation.value)}', 'Estimate: ${eur(valuation.value)}')
                  : context.read<CatalogViewModel>().valuationLoading(v)
                  ? tr('Ocena: nalagam …', 'Estimate: loading …')
                  : tr('Ocena: ni dovolj podatkov', 'Estimate: not enough data'),
              tr('Vloženo: ${eur(garage.investedIn(v))}', 'Invested: ${eur(garage.investedIn(v))}'),
            ].join('\n')),
            isThreeLine: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => VehicleValueScreen(vehicleId: v.id)),
            ),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            children: [
              TextButton(
                child: Text(tr('Uredi', 'Edit')),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => NewVehicleScreen(vehicle: v)),
                ),
              ),
              TextButton(
                child: Text(tr('Servisni dnevnik', 'Service log')),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ServiceLogScreen(vehicleId: v.id)),
                ),
              ),
              TextButton(
                child: Text(tr('Vrednost vozila', 'Vehicle value')),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => VehicleValueScreen(vehicleId: v.id)),
                ),
              ),
              TextButton(
                child: Text(tr('Izbriši', 'Delete')),
                onPressed: () => _delete(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
