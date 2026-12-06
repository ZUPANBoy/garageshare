import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/garage_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's06_new_record_screen.dart';

/// S-05 Servisni dnevnik: records by date (newest first) and total costs (US-03).
class ServiceLogScreen extends StatelessWidget {
  const ServiceLogScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final vehicle = garage.vehicleById(vehicleId);
    if (vehicle == null) {
      return Scaffold(appBar: AppBar(), body: const ErrorView(message: 'Vozilo ne obstaja'));
    }
    final records = garage.servicesOf(vehicleId);
    return Scaffold(
      appBar: AppBar(title: Text('Servisni dnevnik: ${vehicle.label}')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Nov zapis'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => NewRecordScreen(vehicleId: vehicleId)),
        ),
      ),
      body: !garage.servicesLoaded(vehicleId)
          ? const LoadingView()
          : records.isEmpty
          ? const MessageView(icon: Icons.receipt_long_outlined, message: 'V dnevniku še ni zapisov')
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                ListTile(
                  title: const Text('Skupni stroški'),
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
                  ),
              ],
            ),
    );
  }
}
