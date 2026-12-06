import 'dart:convert';

import 'package:flutter/services.dart';

import '../logic/vehicle_catalog.dart';

/// The make/model/engine list bundled with the app (assets/vehicle_catalog.json).
/// It is static reference data, so it ships with the app and works offline.
class VehicleCatalogRepository {
  static VehicleCatalog? _cache;

  Future<VehicleCatalog> load() async {
    if (_cache != null) return _cache!;
    try {
      final raw = await rootBundle.loadString('assets/vehicle_catalog.json');
      return _cache = VehicleCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return VehicleCatalog.empty; // free text input still works
    }
  }
}
