import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/write_result.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import '../l10n/lang.dart';

/// S-13 Moja naročila: orders with their current status, updated live, "Prekliči" while placed
/// (US-05, US-12).
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  Future<void> _cancel(BuildContext context, PartOrder o) async {
    final garage = context.read<GarageViewModel>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Prekliči naročilo?', 'Cancel the order?')),
        content: Text(tr(
          'Naročilo za ${eur(o.totalEur)} bo preklicano in se ne bo več štelo v vloženi denar.',
          'The order of ${eur(o.totalEur)} will be cancelled and no longer counted as invested.',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('Ne', 'No'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(tr('Prekliči', 'Cancel'))),
        ],
      ),
    );
    if (ok != true) return;
    final result = await garage.cancelOrder(o);
    if (!context.mounted) return;
    showSnack(
      context,
      result.message ??
          (result.outcome == WriteOutcome.queued
              ? tr('Preklic bo poslan ob povezavi', 'The cancellation will be sent when online')
              : tr('Naročilo preklicano', 'Order cancelled')),
    );
  }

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
                final tile = ListTile(
                  title: Text(eur(o.totalEur)),
                  subtitle: Text([
                    if (o.createdAt != null) date(o.createdAt!),
                    if (vehicle != null) vehicle.label,
                    o.items.map((it) => '${it.qty} × ${it.name}').join(', '),
                  ].join(' · ')),
                  trailing: Chip(label: Text(orderStatusLabel(o.status))),
                );
                if (!garage.canCancel(o)) return tile;
                return Column(
                  children: [
                    tile,
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: TextButton(
                          onPressed: () => _cancel(context, o),
                          child: Text(tr('Prekliči', 'Cancel')),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
