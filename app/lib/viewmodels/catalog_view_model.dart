import 'package:flutter/foundation.dart';

import '../logic/compatibility.dart';
import '../logic/part_search.dart';
import '../logic/valuation.dart';
import '../models/catalog.dart';
import '../models/vehicle.dart';
import '../repositories/catalog_repository.dart';

/// Catalog loaded once and kept in memory; all searching and filtering happens here.
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel(this._repo);
  final CatalogRepository _repo;

  Catalog? _catalog;
  bool loading = false;
  String? error;

  bool get loaded => _catalog != null;
  List<ServiceTask> get tasks => _catalog?.tasks ?? const [];
  List<Part> get parts => _catalog?.parts ?? const [];

  Future<void> load({bool force = false}) async {
    if (loading || (loaded && !force)) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      _catalog = await _repo.load();
    } catch (_) {
      error = 'Kataloga ni bilo mogoče naložiti';
    }
    loading = false;
    notifyListeners();
  }

  ServiceTask? taskById(String? id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  Offer offerOf(Part p) => Offer(p, _catalog?.suppliers[p.supplierId]);

  List<ServiceTask> tasksFor(Vehicle? v) => tasks
      .where((t) => isCompatible(t.compatible, v?.label) && engineMatches(t.engines, v?.engine))
      .toList();

  /// Big jobs for this model that stay hidden until the vehicle's engine is entered.
  bool hasEngineTasks(Vehicle v) =>
      (v.engine ?? '').trim().isEmpty &&
      tasks.any((t) => t.engines.isNotEmpty && isCompatible(t.compatible, v.label));

  /// Compatible offers of the task's parts, grouped by partNumber (in task order), each group
  /// sorted by price ascending. Parts without compatible offers are left out.
  List<List<Offer>> offersForTask(ServiceTask task, Vehicle? v) {
    final groups = <List<Offer>>[];
    for (final pn in task.partNumbers) {
      final offers = parts
          .where((p) => p.partNumber == pn && isCompatible(p.compatible, v?.label))
          .map(offerOf)
          .toList()
        ..sort((a, b) => a.part.priceEur.compareTo(b.part.priceEur));
      if (offers.isNotEmpty) groups.add(offers);
    }
    return groups;
  }

  /// A6 on the cached catalog.
  List<Offer> search(String query, Vehicle? v, {required bool onlyCompatible}) => searchParts<Part>(
    catalog: parts,
    fields: (p) => p.searchable,
    query: query,
    vehicleLabel: v?.label,
    onlyCompatible: onlyCompatible,
  ).map(offerOf).toList();

  /// A5 for one vehicle; null when there are not enough listings.
  Valuation? valuationFor(Vehicle v) {
    final listings = (_catalog?.listings ?? const <MarketListing>[])
        .where((l) => sameMakeModel(l.make, l.model, v.make, v.model))
        .map((l) => l.point)
        .toList();
    return estimateValue(year: v.year, odometerKm: v.odometerKm, listings: listings);
  }
}
