import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../session.dart';
import '../viewmodels/cart_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../viewmodels/write_result.dart';
import '../widgets/format.dart';
import 's13_my_orders_screen.dart';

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
        title: Text(queued ? 'Naročilo bo oddano ob povezavi' : 'Naročilo oddano'),
        content: Text('Skupni znesek z vključenim 22 % DDV: ${eur(total)}\nStanje: oddano'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('V redu')),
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
      appBar: AppBar(title: const Text('Potrditev naročila')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _address,
            decoration: InputDecoration(
              labelText: 'Naslov dostave',
              border: const OutlineInputBorder(),
              errorText: _error == 'Naslov dostave je obvezen' ? _error : null,
            ),
            maxLines: 2,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 16),
          Text('Povzetek', style: text.titleMedium),
          ListTile(
            leading: const Icon(Icons.directions_car),
            title: Text(vehicle?.label ?? 'Ni izbranega vozila'),
            subtitle: const Text('Vozilo naročila'),
          ),
          for (final i in cart.items)
            ListTile(
              dense: true,
              title: Text('${i.qty} × ${i.name}'),
              trailing: Text(eur(i.qty * i.unitPriceEur)),
            ),
          const Divider(),
          ListTile(
            title: const Text('Skupaj z DDV'),
            subtitle: Text('od tega 22 % DDV: ${eur(totals.vatEur)}'),
            trailing: Text(eur(totals.totalEur), style: text.titleLarge),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Plačilo je simulirano (demo), pravega plačila ni.'),
          ),
          if (_error != null && _error != 'Naslov dostave je obvezen')
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          FilledButton(
            onPressed: cart.busy ? null : _submit,
            child: cart.busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Oddaj naročilo'),
          ),
        ],
      ),
    );
  }
}
