import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/cart_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's10_order_confirm_screen.dart';

/// S-09 Košarica: items, quantities, total with VAT, vehicle, "Naprej" (US-05).
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    final garage = context.watch<GarageViewModel>();
    final totals = cart.totals;
    return Scaffold(
      appBar: AppBar(title: const Text('Košarica')),
      body: cart.isEmpty
          ? const MessageView(icon: Icons.shopping_cart_outlined, message: 'Košarica je prazna')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final i in cart.items)
                  Card(
                    child: ListTile(
                      title: Text(i.name),
                      subtitle: Text('${i.supplierName} · ${eur(i.unitPriceEur)} / kos'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Zmanjšaj količino',
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => cart.setQty(i.partId, i.qty - 1),
                          ),
                          Text('${i.qty}', style: Theme.of(context).textTheme.titleMedium),
                          IconButton(
                            tooltip: 'Povečaj količino',
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => cart.setQty(i.partId, i.qty + 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                if (garage.vehicles.isEmpty)
                  const Text('Za naročilo najprej dodajte vozilo v garažo.')
                else
                  const VehiclePicker(),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Skupaj z DDV'),
                  subtitle: Text('od tega 22 % DDV: ${eur(totals.vatEur)}'),
                  trailing: Text(eur(totals.totalEur), style: Theme.of(context).textTheme.titleLarge),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: garage.selectedVehicle == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const OrderConfirmScreen()),
                        ),
                  child: const Text('Naprej'),
                ),
              ],
            ),
    );
  }
}
