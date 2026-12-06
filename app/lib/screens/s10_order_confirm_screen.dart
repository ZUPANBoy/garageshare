import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../session.dart';
import '../viewmodels/cart_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/write_result.dart';
import '../widgets/format.dart';
import 's13_my_orders_screen.dart';
import '../l10n/lang.dart';

/// S-10 Potrditev naročila: delivery address, summary, "Oddaj naročilo" (US-05).
/// Payment is simulated: the order is only a Firestore document with status "placed".
class OrderConfirmScreen extends StatefulWidget {
  const OrderConfirmScreen({super.key});

  @override
  State<OrderConfirmScreen> createState() => _OrderConfirmScreenState();
}

class _OrderConfirmScreenState extends State<OrderConfirmScreen> {
  final _address = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cart = context.read<CartViewModel>();
    final vehicle = context.read<GarageViewModel>().selectedVehicle;
    final total = cart.totals.totalEur;
    final result = await cart.placeOrder(
      uid: context.read<Session>().uid,
      vehicleId: vehicle?.id,
      address: _address.text,
    );
    if (!mounted) return;
    if (!result.ok) {
      setState(() => _error = result.message);
      return;
    }
    final queued = result.outcome == WriteOutcome.queued;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(queued ? tr('Naročilo bo oddano ob povezavi', 'The order will be placed when online') : tr('Naročilo oddano', 'Order placed')),
        content: Text(tr('Skupni znesek z vključenim 22 % DDV: ${eur(total)}\nStanje: oddano', 'Total incl. 22 % VAT: ${eur(total)}\nStatus: placed')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr('V redu', 'OK'))),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context)
      ..popUntil((r) => r.isFirst)
      ..push(MaterialPageRoute(builder: (_) => const MyOrdersScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    final vehicle = context.watch<GarageViewModel>().selectedVehicle;
    final totals = cart.totals;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Potrditev naročila', 'Confirm order'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _address,
            decoration: InputDecoration(
              labelText: tr('Naslov dostave', 'Delivery address'),
              border: const OutlineInputBorder(),
              errorText: _error == tr('Naslov dostave je obvezen', 'Delivery address is required') ? _error : null,
            ),
            maxLines: 2,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 16),
          Text(tr('Povzetek', 'Summary'), style: text.titleMedium),
          ListTile(
            leading: const Icon(Icons.directions_car),
            title: Text(vehicle?.label ?? tr('Ni izbranega vozila', 'No vehicle selected')),
            subtitle: Text(tr('Vozilo naročila', 'Vehicle for this order')),
          ),
          for (final i in cart.items)
            ListTile(
              dense: true,
              title: Text('${i.qty} × ${i.name}'),
              trailing: Text(eur(i.qty * i.unitPriceEur)),
            ),
          const Divider(),
          ListTile(
            title: Text(tr('Skupaj z DDV', 'Total incl. VAT')),
            subtitle: Text(tr('od tega 22 % DDV: ${eur(totals.vatEur)}', 'of which 22 % VAT: ${eur(totals.vatEur)}')),
            trailing: Text(eur(totals.totalEur), style: text.titleLarge),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(tr('Plačilo je simulirano (demo), pravega plačila ni.', 'Payment is simulated (demo), there is no real payment.')),
          ),
          if (_error != null && _error != tr('Naslov dostave je obvezen', 'Delivery address is required'))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          FilledButton(
            onPressed: cart.busy ? null : _submit,
            child: cart.busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(tr('Oddaj naročilo', 'Place order')),
          ),
        ],
      ),
    );
  }
}
