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
      appBar: AppBar(title: const Text('Garaža')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Dodaj vozilo'),
        onPressed: () => _addVehicle(context),
      ),
      body: garage.loading
          ? const LoadingView()
          : garage.error != null
          ? ErrorView(message: garage.error!)
          : garage.vehicles.isEmpty
          ? const MessageView(icon: Icons.garage_outlined, message: 'V garaži še ni vozil')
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
  return '$n $word brez ocene';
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
            Text('Skupaj za garažo', style: style.titleMedium),
            const SizedBox(height: 8),
            row('Skupna vrednost (ocena)', eur(t.garageValue)),
            row('Skupaj vloženo', eur(t.garageInvested)),
            row('Razlika', eur(t.difference)),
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
                  ? 'Ocena: ${eur(valuation.value)}'
                  : context.read<CatalogViewModel>().valuationLoading(v)
                  ? 'Ocena: nalagam …'
                  : 'Ocena: ni dovolj podatkov',
              'Vloženo: ${eur(garage.investedIn(v))}',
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
                child: const Text('Uredi'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => NewVehicleScreen(vehicle: v)),
                ),
              ),
              TextButton(
                child: const Text('Servisni dnevnik'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ServiceLogScreen(vehicleId: v.id)),
                ),
              ),
              TextButton(
                child: const Text('Vrednost vozila'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => VehicleValueScreen(vehicleId: v.id)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
