import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/catalog.dart';
import 'firestore_util.dart';

class Catalog {
  const Catalog({
    required this.tasks,
    required this.parts,
    required this.suppliers,
  });
  final List<ServiceTask> tasks;
  final List<Part> parts;
  final Map<String, Supplier> suppliers;
}

/// Read-only catalog collections. Loaded once per session; Firestore falls back to the
/// local cache when offline.
class CatalogRepository {
  CatalogRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  Future<List<T>> _all<T>(String name, T Function(String, Map<String, dynamic>) f) async {
    final s = await _db.collection(name).get();
    return s.docs.map((d) => f(d.id, decode(d.data()))).toList();
  }

  Future<Catalog> load() async {
    final results = await Future.wait([
      _all('tasks', ServiceTask.fromMap),
      _all('parts', Part.fromMap),
      _all('suppliers', Supplier.fromMap),
    ]);
    final suppliers = results[2] as List<Supplier>;
    return Catalog(
      tasks: results[0] as List<ServiceTask>,
      parts: results[1] as List<Part>,
      suppliers: {for (final s in suppliers) s.id: s},
    );
  }

  /// Market listings of one make and model (A5). There are thousands of listings, so only the
  /// ones for the user's vehicles are read, by the normalized `label` ("vw golf iv").
  Future<List<MarketListing>> listingsFor(String label) async {
    final s = await _db.collection('marketListings').where('label', isEqualTo: label).get();
    // Offline with nothing cached yet: no answer, not "no listings" (the caller asks again later).
    if (s.docs.isEmpty && s.metadata.isFromCache) throw const OfflineNoData();
    return s.docs.map((d) => MarketListing.fromMap(d.id, decode(d.data()))).toList();
  }
}

class OfflineNoData implements Exception {
  const OfflineNoData();
}
