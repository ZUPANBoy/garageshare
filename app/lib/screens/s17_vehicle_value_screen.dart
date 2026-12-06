import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/valuation.dart';
import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import '../l10n/lang.dart';

/// S-17 Vrednost vozila: estimate (A5) with range, listing count and data month, and the money
/// invested (A4) with a breakdown (US-09, US-10). Recomputed on every build, so new km count.
class VehicleValueScreen extends StatelessWidget {
  const VehicleValueScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final catalog = context.watch<CatalogViewModel>();
    final v = garage.vehicleById(vehicleId);
    if (v == null) {
      return Scaffold(appBar: AppBar(), body: ErrorView(message: tr('Vozilo ne obstaja', 'The vehicle does not exist')));
    }
    final valuation = catalog.loaded ? catalog.valuationFor(v) : null;
    final invested = garage.investedIn(v);
    final text = Theme.of(context).textTheme;

    Widget row(String label, double value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: bold ? text.titleMedium : null)),
          const SizedBox(width: 8),
          Text(eur(value), style: bold ? text.titleMedium : null),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(tr('Vrednost vozila', 'Vehicle value'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${v.label} (${v.year}), ${km(v.odometerKm)}', style: text.titleMedium),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: catalog.loading || (valuation == null && catalog.valuationLoading(v))
                  ? const LoadingView()
                  : catalog.error != null
                  ? Text(catalog.error!)
                  : valuation == null
                  ? Text(tr('Za to vozilo ni dovolj tržnih podatkov', 'Not enough market data for this vehicle'))
                  : _ValuationBody(valuation),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr('Vloženo', 'Invested'), style: text.titleMedium),
                  const SizedBox(height: 8),
                  row(tr('Nakupna cena', 'Purchase price'), v.purchasePriceEur ?? 0),
                  row(tr('Servisi', 'Services'), garage.serviceCostsOf(v)),
                  row(tr('Naročeni deli', 'Ordered parts'), garage.ordersTotalOf(v)),
                  const Divider(),
                  row(tr('Vloženo skupaj', 'Total invested'), invested, bold: true),
                  if (valuation != null) row(tr('Razlika (ocena − vloženo)', 'Difference (estimate − invested)'), valuation.value - invested, bold: true),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ValuationBody extends StatelessWidget {
  const _ValuationBody(this.v);
  final Valuation v;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Ocena', 'Estimate'), style: text.labelLarge),
        Text(eur(v.value), style: text.displaySmall),
        const SizedBox(height: 4),
        Text(tr('Razpon: ${eur(v.low)} do ${eur(v.high)}', 'Range: ${eur(v.low)} to ${eur(v.high)}')),
        const SizedBox(height: 8),
        Text(
          tr(
            'Na podlagi ${v.listingCount} oglasov, podatki za ${dataMonth(v.dataMonth)}. '
                'Oglasi so ocenjeni z modelom amortizacije (niso pravi oglasi), osvežujejo se vsake 3 mesece.',
            'Based on ${v.listingCount} listings, data for ${dataMonth(v.dataMonth)}. '
                'The listings are estimated with a depreciation model (not real ads) and refresh every 3 months.',
          ),
          style: text.bodySmall,
        ),
      ],
    );
  }
}
