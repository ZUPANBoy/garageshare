import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import '../l10n/lang.dart';

/// S-13 Moja naročila: orders with their current status, updated live (US-05, US-12).
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final orders = garage.orders;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Moja naročila', 'My orders'))),
      body: garage.ordersLoading
          ? const LoadingView()
          : garage.ordersError != null
          ? ErrorView(message: garage.ordersError!)
          : orders.isEmpty
          ? MessageView(icon: Icons.receipt_outlined, message: tr('Ni še nobenega naročila', 'No orders yet'))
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
