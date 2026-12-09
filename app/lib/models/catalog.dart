// Catalog data (read only in the app): tasks, parts, suppliers, market listings.

import '../l10n/lang.dart';
import '../logic/part_search.dart';
import '../logic/valuation.dart';

List<String> _strings(dynamic v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];

/// English texts of a catalog document live in its `en` map (e.g. `en.name`); Slovenian in the root.
Map<String, dynamic> _en(Map<String, dynamic> m) =>
    (m['en'] as Map?)?.cast<String, dynamic>() ?? const {};

List<String>? _stringsOrNull(dynamic v) => v == null ? null : _strings(v);

/// `kind` in Firestore: `small` (default), `big` (major job), `other` (occasional repair, e.g. spark
/// plugs or the battery) or `upgrade` (comfort and looks DIY, e.g. speakers or a head unit).
/// `other` and `upgrade` have no interval, so no due state and no reminders.
enum TaskKind { small, big, other, upgrade }

class ServiceTask {
  const ServiceTask({
    required this.id,
    required this._name,
    this._description = '',
    required this.intervalKm,
    required this.intervalMonths,
    this._steps = const [],
    this._tools = const [],
    this.compatible = const [],
    this.partNumbers = const [],
    this.kind = TaskKind.small,
    this.engines = const [],
    this.nameEn,
    this.descriptionEn,
    this.stepsEn,
    this.toolsEn,
  });

  final String id;
  final String _name;
  final String _description;
  final List<String> _steps;
  final List<String> _tools;
  final String? nameEn;
  final String? descriptionEn;
  final List<String>? stepsEn;
  final List<String>? toolsEn;

  String get name => tr(_name, nameEn ?? _name);
  String get description => tr(_description, descriptionEn ?? _description);
  List<String> get steps => Lang.isSl ? _steps : (stepsEn ?? _steps);
  List<String> get tools => Lang.isSl ? _tools : (toolsEn ?? _tools);

  final int intervalKm;
  final int intervalMonths;
  final List<String> compatible;
  final List<String> partNumbers;

  final TaskKind kind;
  bool get big => kind == TaskKind.big;

  /// Small and big services: the tasks with intervals (A1).
  bool get maintenance => kind == TaskKind.small || kind == TaskKind.big;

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
    kind: TaskKind.values.firstWhere((k) => k.name == m['kind'], orElse: () => TaskKind.small),
    engines: _strings(m['engines']),
    nameEn: _en(m)['name'] as String?,
    descriptionEn: _en(m)['description'] as String?,
    stepsEn: _stringsOrNull(_en(m)['steps']),
    toolsEn: _stringsOrNull(_en(m)['tools']),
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
    required this._name,
    required this.sku,
    required this._category,
    required this.priceEur,
    required this.supplierId,
    required this.compatible,
    required this.inStock,
    this.nameEn,
    this.categoryEn,
  });

  final String id;
  final String partNumber;
  final String _name;
  final String sku;
  final String _category;
  final String? nameEn;
  final String? categoryEn;

  String get name => tr(_name, nameEn ?? _name);
  String get category => tr(_category, categoryEn ?? _category);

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
    nameEn: _en(m)['name'] as String?,
    categoryEn: _en(m)['category'] as String?,
  );

  /// Search matches the Slovenian and the English name and category.
  SearchablePart get searchable => SearchablePart(
    name: '$_name ${nameEn ?? ''}',
    sku: sku,
    partNumber: partNumber,
    category: '$_category ${categoryEn ?? ''}',
    priceEur: priceEur,
    compatible: compatible,
    filterCategory: category,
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
    this.kw,
  });

  final String id;
  final String make;
  final String model;
  final int year;
  final int odometerKm;
  final double priceEur;
  final String listedOn;
  final int? kw;

  factory MarketListing.fromMap(String id, Map<String, dynamic> m) => MarketListing(
    id: id,
    make: m['make'] as String? ?? '',
    model: m['model'] as String? ?? '',
    year: (m['year'] as num?)?.toInt() ?? 0,
    odometerKm: (m['odometerKm'] as num?)?.toInt() ?? 0,
    priceEur: (m['priceEur'] as num?)?.toDouble() ?? 0,
    listedOn: m['listedOn'] as String? ?? '',
    kw: (m['kw'] as num?)?.toInt(),
  );

  ListingPoint get point => ListingPoint(
    year: year,
    odometerKm: odometerKm,
    priceEur: priceEur,
    listedOn: listedOn,
    kw: kw,
  );
}
