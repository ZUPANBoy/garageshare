import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/garage_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's06_new_record_screen.dart';
import '../l10n/lang.dart';

/// S-05 Servisni dnevnik: records by date (newest first) and total costs; tap a record to edit (US-03).
class ServiceLogScreen extends StatelessWidget {
  const ServiceLogScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final vehicle = garage.vehicleById(vehicleId);
    if (vehicle == null) {
      return Scaffold(appBar: AppBar(), body: ErrorView(message: tr('Vozilo ne obstaja', 'The vehicle does not exist')));
    }
    final records = garage.servicesOf(vehicleId);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Servisni dnevnik: ${vehicle.label}', 'Service log: ${vehicle.label}'))),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(tr('Nov zapis', 'New record')),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => NewRecordScreen(vehicleId: vehicleId)),
        ),
      ),
      body: !garage.servicesLoaded(vehicleId)
          ? const LoadingView()
          : records.isEmpty
          ? MessageView(icon: Icons.receipt_long_outlined, message: tr('V dnevniku še ni zapisov', 'No records in the log yet'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                ListTile(
                  title: Text(tr('Skupni stroški', 'Total costs')),
                  trailing: Text(eur(garage.serviceCostsOf(vehicle)),
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                const Divider(height: 1),
                for (final r in records)
                  ListTile(
                    title: Text(r.title),
                    subtitle: Text([
                      '${date(r.date)} · ${km(r.odometerKm)}',
                      if (r.note != null && r.note!.isNotEmpty) r.note!,
                    ].join('\n')),
                    trailing: r.costEur == null ? null : Text(eur(r.costEur!)),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => NewRecordScreen(vehicleId: vehicleId, record: r)),
                    ),
                  ),
              ],
            ),
    );
  }
}
