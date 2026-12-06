import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';

/// S-13 Moja naročila: orders with their current status, updated live (US-05, US-12).
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final orders = garage.orders;
    return Scaffold(
      appBar: AppBar(title: const Text('Moja naročila')),
      body: garage.ordersLoading
          ? const LoadingView()
          : garage.ordersError != null
          ? ErrorView(message: garage.ordersError!)
          : orders.isEmpty
          ? const MessageView(icon: Icons.receipt_outlined, message: 'Ni še nobenega naročila')
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final o = orders[i];
                final vehicle = garage.vehicleById(o.vehicleId);
                return ListTile(
                  title: Text(eur(o.totalEur)),
                  subtitle: Text([
                    if (o.createdAt != null) date(o.createdAt!),
                    if (vehicle != null) vehicle.label,
                    o.items.map((it) => '${it.qty} × ${it.name}').join(', '),
                  ].join(' · ')),
                  trailing: Chip(label: Text(orderStatusLabel(o.status))),
                );
              },
            ),
    );
  }
}
