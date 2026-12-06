// Catalog data (read only in the app): tasks, parts, suppliers, market listings.

import '../logic/part_search.dart';
import '../logic/valuation.dart';

List<String> _strings(dynamic v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];

class ServiceTask {
  const ServiceTask({
    required this.id,
    required this.name,
    this.description = '',
    required this.intervalKm,
    required this.intervalMonths,
    this.steps = const [],
    this.tools = const [],
    this.compatible = const [],
    this.partNumbers = const [],
    this.big = false,
    this.engines = const [],
  });

  final String id;
  final String name;
  final String description;
  final int intervalKm;
  final int intervalMonths;
  final List<String> steps;
  final List<String> tools;
  final List<String> compatible;
  final List<String> partNumbers;

  /// `kind: "big"` in Firestore: a major job (timing belt, clutch), shown in its own section.
  final bool big;

  /// Engines the task applies to (name prefixes, e.g. "1.9 TDI"); empty = every engine.
  final List<String> engines;

  factory ServiceTask.fromMap(String id, Map<String, dynamic> m) => ServiceTask(
    id: id,
    name: m['name'] as String? ?? '',
    description: m['description'] as String? ?? '',
    intervalKm: (m['intervalKm'] as num?)?.toInt() ?? 0,
    intervalMonths: (m['intervalMonths'] as num?)?.toInt() ?? 0,
    steps: _strings(m['steps']),
    tools: _strings(m['tools']),
    compatible: _strings(m['compatible']),
    partNumbers: _strings(m['partNumbers']),
    big: m['kind'] == 'big',
    engines: _strings(m['engines']),
  );
}

class Supplier {
  const Supplier({required this.id, required this.name, required this.deliveryDays});
  final String id;
  final String name;
  final int deliveryDays;

  factory Supplier.fromMap(String id, Map<String, dynamic> m) => Supplier(
    id: id,
    name: m['name'] as String? ?? '',
    deliveryDays: (m['deliveryDays'] as num?)?.toInt() ?? 0,
  );
}

class Part {
  const Part({
    required this.id,
    required this.partNumber,
    required this.name,
    required this.sku,
    required this.category,
    required this.priceEur,
    required this.supplierId,
    required this.compatible,
    required this.inStock,
  });

  final String id;
  final String partNumber;
  final String name;
  final String sku;
  final String category;

  /// Includes 22 % VAT.
  final double priceEur;
  final String supplierId;
  final List<String> compatible;
  final bool inStock;

  factory Part.fromMap(String id, Map<String, dynamic> m) => Part(
    id: id,
    partNumber: m['partNumber'] as String? ?? '',
    name: m['name'] as String? ?? '',
    sku: m['sku'] as String? ?? '',
    category: m['category'] as String? ?? '',
    priceEur: (m['priceEur'] as num?)?.toDouble() ?? 0,
    supplierId: m['supplierId'] as String? ?? '',
    compatible: _strings(m['compatible']),
    inStock: m['inStock'] as bool? ?? false,
  );

  SearchablePart get searchable => SearchablePart(
    name: name,
    sku: sku,
    partNumber: partNumber,
    category: category,
    priceEur: priceEur,
    compatible: compatible,
  );
}

/// A part from one supplier, with the supplier's name and delivery time.
class Offer {
  const Offer(this.part, this.supplier);
  final Part part;
  final Supplier? supplier;

  String get supplierName => supplier?.name ?? part.supplierId;
  int? get deliveryDays => supplier?.deliveryDays;
}

class MarketListing {
  const MarketListing({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.odometerKm,
    required this.priceEur,
    required this.listedOn,
  });

  final String id;
  final String make;
  final String model;
  final int year;
  final int odometerKm;
  final double priceEur;
  final String listedOn;

  factory MarketListing.fromMap(String id, Map<String, dynamic> m) => MarketListing(
    id: id,
    make: m['make'] as String? ?? '',
    model: m['model'] as String? ?? '',
    year: (m['year'] as num?)?.toInt() ?? 0,
    odometerKm: (m['odometerKm'] as num?)?.toInt() ?? 0,
    priceEur: (m['priceEur'] as num?)?.toDouble() ?? 0,
    listedOn: m['listedOn'] as String? ?? '',
  );

  ListingPoint get point =>
      ListingPoint(year: year, odometerKm: odometerKm, priceEur: priceEur, listedOn: listedOn);
}
