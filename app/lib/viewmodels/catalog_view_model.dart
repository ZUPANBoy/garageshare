import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logic/compatibility.dart';
import '../logic/part_search.dart';
import '../logic/valuation.dart';
import '../models/catalog.dart';
import '../models/vehicle.dart';
import '../repositories/catalog_repository.dart';
import '../l10n/lang.dart';

/// Catalog loaded once and kept in memory; all searching and filtering happens here.
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel(this._repo);
  final CatalogRepository _repo;

  Catalog? _catalog;
  bool loading = false;

  /// Market listings per normalized "make model", read on first use.
  final _listings = <String, List<MarketListing>>{};
  final _fetching = <String>{};
  bool _disposed = false;
  String? error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool get loaded => _catalog != null;
  List<ServiceTask> get tasks => _catalog?.tasks ?? const [];
  List<Part> get parts => _catalog?.parts ?? const [];

  Future<void> load({bool force = false}) async {
    if (loading || (loaded && !force)) return;
    loading = true;
    error = null;
    notifyListeners();
    if (force) _listings.clear();
    try {
      _catalog = await _repo.load();
    } catch (_) {
      error = tr('Kataloga ni bilo mogoče naložiti', 'The catalog could not be loaded');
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

  bool _fits(ServiceTask t, Vehicle? v) =>
      isCompatible(t.compatible, v?.label) && engineMatches(t.engines, v?.engine);

  static int _byName(ServiceTask a, ServiceTask b) => a.name.compareTo(b.name);

  /// Maintenance tasks (small and big services) for the vehicle: these have intervals (A1).
  List<ServiceTask> tasksFor(Vehicle? v) =>
      tasks.where((t) => t.maintenance && _fits(t, v)).toList()..sort(_byName);

  /// One group without an interval for the vehicle (S-18): `other` repairs or `upgrade` projects.
  List<ServiceTask> tasksOfKind(TaskKind kind, Vehicle? v) =>
      tasks.where((t) => t.kind == kind && _fits(t, v)).toList()..sort(_byName);

  /// Part categories for the filter on S-16, in the app language, alphabetical (A6).
  List<String> get categories => ({for (final p in parts) p.category}.toList()..sort());

  /// Big jobs for this model that stay hidden until the vehicle's engine is entered.
  bool hasEngineTasks(Vehicle v) =>
      (v.engine ?? '').trim().isEmpty &&
      tasks.any((t) => t.engines.isNotEmpty && isCompatible(t.compatible, v.label));

  /// Compatible offers of the task's parts, grouped by partNumber (in task order), each group
  /// sorted by price ascending. Parts without compatible offers are left out.
  List<List<Offer>> offersForTask(ServiceTask task, Vehicle? v) {
    final groups = <List<Offer>>[];
    for (final pn in task.partNumbers) {
      final offers =
          parts
              .where((p) => p.partNumber == pn && isCompatible(p.compatible, v?.label))
              .map(offerOf)
              .toList()
            ..sort((a, b) => a.part.priceEur.compareTo(b.part.priceEur));
      if (offers.isNotEmpty) groups.add(offers);
    }
    return groups;
  }

  /// A6 on the cached catalog.
  List<Offer> search(String query, Vehicle? v, {required bool onlyCompatible, String? category}) =>
      searchParts<Part>(
    catalog: parts,
    fields: (p) => p.searchable,
    query: query,
    category: category,
    vehicleLabel: v?.label,
    onlyCompatible: onlyCompatible,
  ).map(offerOf).toList();

  static String _labelKey(Vehicle v) => normalizeName('${v.make} ${v.model}');

  /// True while the listings for this vehicle are still being read.
  bool valuationLoading(Vehicle v) => !_listings.containsKey(_labelKey(v));

  void _fetchListings(String key) {
    if (!_fetching.add(key)) return;
    _repo
        .listingsFor(key)
        .then((l) => _listings[key] = l, onError: (_) {
          _listings[key] = const <MarketListing>[];
          // Offline or failed: show "not enough data" for now and ask again in 30 s.
          Timer(const Duration(seconds: 30), () {
            if (_disposed) return;
            _listings.remove(key);
            notifyListeners();
          });
        })
        .whenComplete(() {
          _fetching.remove(key);
          if (!_disposed) notifyListeners();
        });
  }

  /// A5 for one vehicle; null when there are not enough listings (or they are still loading).
  Valuation? valuationFor(Vehicle v) {
    final key = _labelKey(v);
    final loaded = _listings[key];
    if (loaded == null) {
      _fetchListings(key);
      return null;
    }
    final listings = loaded
        .where((l) => sameMakeModel(l.make, l.model, v.make, v.model))
        .map((l) => l.point)
        .toList();
    return estimateValue(
      year: v.year,
      odometerKm: v.odometerKm,
      listings: listings,
      kw: kwFromEngine(v.engine),
    );
  }
}
