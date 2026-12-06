import 'package:flutter/foundation.dart';

import '../logic/validation.dart';
import '../logic/vat.dart';
import '../models/cart_item.dart';
import '../models/catalog.dart';
import '../models/order.dart';
import '../repositories/local_repository.dart';
import '../repositories/order_repository.dart';
import 'write_result.dart';
import '../l10n/lang.dart';

/// Local cart (SharedPreferences) and order creation (US-05).
class CartViewModel extends ChangeNotifier {
  CartViewModel(this._local, this._orders) {
    _local.loadCart().then((items) {
      _items = items;
      notifyListeners();
    });
  }

  final LocalRepository _local;
  final OrderRepository _orders;

  List<CartItem> _items = [];
  bool busy = false;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.fold(0, (s, i) => s + i.qty);

  // A3
  OrderTotals get totals => computeTotals(_items.map((i) => (i.qty, i.unitPriceEur)));

  /// Returns false when the part is not in stock.
  bool add(Offer offer) {
    if (!offer.part.inStock) return false;
    final i = _items.indexWhere((c) => c.partId == offer.part.id);
    if (i >= 0) {
      _items[i] = _items[i].copyWith(qty: _items[i].qty + 1);
    } else {
      _items.add(CartItem(
        partId: offer.part.id,
        name: offer.part.name,
        supplierName: offer.supplierName,
        unitPriceEur: offer.part.priceEur,
        qty: 1,
      ));
    }
    _changed();
    return true;
  }

  void setQty(String partId, int qty) {
    final i = _items.indexWhere((c) => c.partId == partId);
    if (i < 0) return;
    if (qty <= 0) {
      _items.removeAt(i);
    } else {
      _items[i] = _items[i].copyWith(qty: qty);
    }
    _changed();
  }

  void _changed() {
    notifyListeners();
    _local.saveCart(_items);
  }

  /// Checks the order; returns the reason it cannot be placed, or null.
  String? validate({required String? vehicleId, required String address}) {
    if (_items.isEmpty) return tr('Košarica je prazna', 'The cart is empty');
    if (vehicleId == null) return tr('Izberite vozilo', 'Choose a vehicle');
    return validateDeliveryAddress(address);
  }

  /// Creates the order with status "placed" for the vehicle and empties the cart.
  Future<WriteResult> placeOrder({
    required String uid,
    required String? vehicleId,
    required String address,
  }) async {
    final reason = validate(vehicleId: vehicleId, address: address);
    if (reason != null) return WriteResult(WriteOutcome.failed, reason);

    busy = true;
    notifyListeners();
    final t = totals;
    final order = PartOrder(
      id: '',
      userId: uid,
      vehicleId: vehicleId!,
      items: _items
          .map((i) => OrderItem(partId: i.partId, name: i.name, qty: i.qty, unitPriceEur: i.unitPriceEur))
          .toList(),
      totalEur: t.totalEur,
      vatEur: t.vatEur,
      deliveryAddress: address.trim(),
      status: 'placed',
    );
    final result = await awaitWrite(_orders.placeOrder(order));
    if (result.ok) {
      _items = [];
      _changed();
    }
    busy = false;
    notifyListeners();
    return result;
  }
}
