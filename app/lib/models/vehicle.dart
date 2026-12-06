import '../logic/compatibility.dart';

class Vehicle {
  const Vehicle({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    this.engine,
    required this.odometerKm,
    this.purchasePriceEur,
    this.createdAt,
  });

  final String id;
  final String make;
  final String model;
  final int year;
  final String? engine;
  final int odometerKm;
  final double? purchasePriceEur;
  final DateTime? createdAt;

  /// `"<make> <model>"`, used for compatibility and market listings.
  String get label => vehicleLabel(make, model);

  factory Vehicle.fromMap(String id, Map<String, dynamic> m) => Vehicle(
    id: id,
    make: m['make'] as String? ?? '',
    model: m['model'] as String? ?? '',
    year: (m['year'] as num?)?.toInt() ?? 0,
    engine: m['engine'] as String?,
    odometerKm: (m['odometerKm'] as num?)?.toInt() ?? 0,
    purchasePriceEur: (m['purchasePriceEur'] as num?)?.toDouble(),
    createdAt: m['createdAt'] as DateTime?,
  );

  /// createdAt is set by the repository (server time).
  Map<String, dynamic> toMap() => {
    'make': make,
    'model': model,
    'year': year,
    if (engine != null && engine!.isNotEmpty) 'engine': engine,
    'odometerKm': odometerKm,
    if (purchasePriceEur != null) 'purchasePriceEur': purchasePriceEur,
  };
}
