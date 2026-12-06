import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/cart_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's10_order_confirm_screen.dart';
import '../l10n/lang.dart';

/// S-09 Košarica: items, quantities, total with VAT, vehicle, "Naprej" (US-05).
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    final garage = context.watch<GarageViewModel>();
    final totals = cart.totals;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Košarica', 'Cart'))),
      body: cart.isEmpty
          ? MessageView(icon: Icons.shopping_cart_outlined, message: tr('Košarica je prazna', 'The cart is empty'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final i in cart.items)
                  Card(
                    child: ListTile(
                      title: Text(i.name),
                      subtitle: Text(tr('${i.supplierName} · ${eur(i.unitPriceEur)} / kos', '${i.supplierName} · ${eur(i.unitPriceEur)} / pc')),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: tr('Zmanjšaj količino', 'Decrease quantity'),
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => cart.setQty(i.partId, i.qty - 1),
                          ),
                          Text('${i.qty}', style: Theme.of(context).textTheme.titleMedium),
                          IconButton(
                            tooltip: tr('Povečaj količino', 'Increase quantity'),
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => cart.setQty(i.partId, i.qty + 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                if (garage.vehicles.isEmpty)
                  Text(tr('Za naročilo najprej dodajte vozilo v garažo.', 'To order, first add a vehicle to the garage.'))
                else
                  const VehiclePicker(),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(tr('Skupaj z DDV', 'Total incl. VAT')),
                  subtitle: Text(tr('od tega 22 % DDV: ${eur(totals.vatEur)}', 'of which 22 % VAT: ${eur(totals.vatEur)}')),
                  trailing: Text(eur(totals.totalEur), style: Theme.of(context).textTheme.titleLarge),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: garage.selectedVehicle == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const OrderConfirmScreen()),
                        ),
                  child: Text(tr('Naprej', 'Continue')),
                ),
              ],
            ),
    );
  }
}
