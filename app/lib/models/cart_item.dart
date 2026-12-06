/// One line of the local cart (SharedPreferences, not Firestore).
class CartItem {
  const CartItem({
    required this.partId,
    required this.name,
    required this.supplierName,
    required this.unitPriceEur,
    required this.qty,
  });

  final String partId;
  final String name;
  final String supplierName;
  final double unitPriceEur;
  final int qty;

  CartItem copyWith({int? qty}) => CartItem(
    partId: partId,
    name: name,
    supplierName: supplierName,
    unitPriceEur: unitPriceEur,
    qty: qty ?? this.qty,
  );

  factory CartItem.fromJson(Map<String, dynamic> m) => CartItem(
    partId: m['partId'] as String,
    name: m['name'] as String,
    supplierName: m['supplierName'] as String? ?? '',
    unitPriceEur: (m['unitPriceEur'] as num).toDouble(),
    qty: (m['qty'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'partId': partId,
    'name': name,
    'supplierName': supplierName,
    'unitPriceEur': unitPriceEur,
    'qty': qty,
  };
}
