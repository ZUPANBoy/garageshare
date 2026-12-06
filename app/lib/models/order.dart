import '../l10n/lang.dart';

class OrderItem {
  const OrderItem({
    required this.partId,
    required this.name,
    required this.qty,
    required this.unitPriceEur,
  });

  final String partId;
  final String name;
  final int qty;
  final double unitPriceEur;

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
    partId: m['partId'] as String? ?? '',
    name: m['name'] as String? ?? '',
    qty: (m['qty'] as num?)?.toInt() ?? 0,
    unitPriceEur: (m['unitPriceEur'] as num?)?.toDouble() ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'partId': partId,
    'name': name,
    'qty': qty,
    'unitPriceEur': unitPriceEur,
  };
}

class PartOrder {
  const PartOrder({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.items,
    required this.totalEur,
    required this.vatEur,
    required this.deliveryAddress,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String vehicleId;
  final List<OrderItem> items;
  final double totalEur;
  final double vatEur;
  final String deliveryAddress;

  /// placed, confirmed, shipped, delivered, cancelled
  final String status;
  final DateTime? createdAt;

  factory PartOrder.fromMap(String id, Map<String, dynamic> m) => PartOrder(
    id: id,
    userId: m['userId'] as String? ?? '',
    vehicleId: m['vehicleId'] as String? ?? '',
    items: ((m['items'] as List?) ?? const [])
        .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList(),
    totalEur: (m['totalEur'] as num?)?.toDouble() ?? 0,
    vatEur: (m['vatEur'] as num?)?.toDouble() ?? 0,
    deliveryAddress: m['deliveryAddress'] as String? ?? '',
    status: m['status'] as String? ?? 'placed',
    createdAt: m['createdAt'] as DateTime?,
  );

  /// createdAt is set by the repository (server time).
  Map<String, dynamic> toMap() => {
    'userId': userId,
    'vehicleId': vehicleId,
    'items': items.map((i) => i.toMap()).toList(),
    'totalEur': totalEur,
    'vatEur': vatEur,
    'deliveryAddress': deliveryAddress,
    'status': status,
  };
}

String orderStatusLabel(String status) => switch (status) {
  'placed' => tr('oddano', 'placed'),
  'confirmed' => tr('potrjeno', 'confirmed'),
  'shipped' => tr('poslano', 'shipped'),
  'delivered' => tr('dostavljeno', 'delivered'),
  'cancelled' => tr('preklicano', 'cancelled'),
  _ => status,
};
