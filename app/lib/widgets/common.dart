import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/service_due.dart';
import '../models/catalog.dart';
import '../screens/s09_cart_screen.dart';
import '../viewmodels/cart_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import 'format.dart';
import 'states.dart';
import '../l10n/lang.dart';

/// Cart icon with item count; opens S-09.
class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartViewModel, int>((c) => c.count);
    return IconButton(
      tooltip: tr('Košarica', 'Cart'),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.shopping_cart_outlined),
      ),
      onPressed: () =>
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
    );
  }
}

/// Coloured chip with the A1 state.
class DueChip extends StatelessWidget {
  const DueChip(this.status, {super.key});
  final DueStatus status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      DueStatus.overdue => (cs.errorContainer, cs.onErrorContainer),
      DueStatus.soon => (cs.tertiaryContainer, cs.onTertiaryContainer),
      DueStatus.ok => (cs.secondaryContainer, cs.onSecondaryContainer),
      DueStatus.noData => (cs.surfaceContainerHighest, cs.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(dueStatusLabel(status), style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
    );
  }
}

/// Dropdown for the selected vehicle (stored on the device).
class VehiclePicker extends StatelessWidget {
  const VehiclePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageViewModel>();
    final selected = garage.selectedVehicle;
    if (selected == null) return const SizedBox.shrink();
    return DropdownButtonFormField<String>(
      initialValue: selected.id,
      key: ValueKey(selected.id),
      isExpanded: true,
      decoration: InputDecoration(labelText: tr('Izbrano vozilo', 'Selected vehicle'), border: OutlineInputBorder()),
      items: [
        for (final v in garage.vehicles)
          DropdownMenuItem(value: v.id, child: Text('${v.label} (${v.year})')),
      ],
      onChanged: (id) {
        if (id != null) garage.selectVehicle(id);
      },
    );
  }
}

/// One supplier offer with price, delivery time, stock and "V košarico".
class OfferTile extends StatelessWidget {
  const OfferTile(this.offer, {super.key, this.showName = true});
  final Offer offer;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final p = offer.part;
    final days = offer.deliveryDays;
    final subtitle = [
      if (showName) offer.supplierName,
      if (!showName) '${offer.supplierName}, ${p.sku}',
      if (days != null) deliveryDays(days),
      if (!p.inStock) tr('Ni na zalogi', 'Out of stock'),
    ].join(' · ');
    return ListTile(
      title: Text(showName ? p.name : eur(p.priceEur)),
      subtitle: Text(subtitle),
      leading: showName ? null : const Icon(Icons.storefront_outlined),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showName) Text(eur(p.priceEur), style: Theme.of(context).textTheme.titleMedium),
          if (p.inStock)
            IconButton(
              tooltip: tr('V košarico', 'Add to cart'),
              icon: const Icon(Icons.add_shopping_cart),
              onPressed: () {
                context.read<CartViewModel>().add(offer);
                showSnack(context, tr('Dodano v košarico: ${p.name}', 'Added to cart: ${p.name}'));
              },
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}
