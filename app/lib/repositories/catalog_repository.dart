import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/catalog.dart';
import 'firestore_util.dart';

class Catalog {
  const Catalog({
    required this.tasks,
    required this.parts,
    required this.suppliers,
    required this.listings,
  });
  final List<ServiceTask> tasks;
  final List<Part> parts;
  final Map<String, Supplier> suppliers;
  final List<MarketListing> listings;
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
      _all('marketListings', MarketListing.fromMap),
    ]);
    final suppliers = results[2] as List<Supplier>;
    return Catalog(
      tasks: results[0] as List<ServiceTask>,
      parts: results[1] as List<Part>,
      suppliers: {for (final s in suppliers) s.id: s},
      listings: results[3] as List<MarketListing>,
    );
  }
}
