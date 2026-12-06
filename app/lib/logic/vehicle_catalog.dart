// US-02: vehicle catalog for the "Novo vozilo" form (make -> model generation -> engine).
// Pure Dart: parsing and filtering only, the JSON is loaded by VehicleCatalogRepository.

import 'part_search.dart' show normalizeSearch;

const fuelLabels = {
  'B': 'bencin',
  'D': 'dizel',
  'H': 'hibrid',
  'P': 'priključni hibrid',
  'E': 'elektrika',
};

class EngineOption {
  const EngineOption({required this.name, required this.fuel, required this.kw, required this.hp});
  final String name;
  final String fuel;
  final int kw;
  final int hp;

  /// Stored in `vehicles.engine`, e.g. "1.9 TDI 66 kW (90 KM)".
  String get label => '$name $kw kW ($hp KM)';

  String get fuelLabel => fuelLabels[fuel] ?? fuel;
}

class ModelOption {
  const ModelOption({required this.name, required this.from, this.to, required this.engines});
  final String name;
  final int from;

  /// Last production year, null when still produced.
  final int? to;
  final List<EngineOption> engines;

  String get years => '$from–${to ?? ''}';

  bool coversYear(int year) => year >= from && year <= (to ?? 9999);
}

class MakeOption {
  const MakeOption({required this.name, required this.models});
  final String name;
  final List<ModelOption> models;
}

class VehicleCatalog {
  const VehicleCatalog(this.makes);
  final List<MakeOption> makes;

  static const empty = VehicleCatalog([]);

  factory VehicleCatalog.fromJson(Map<String, dynamic> json) => VehicleCatalog([
    for (final m in json['makes'] as List)
      MakeOption(
        name: m['name'] as String,
        models: [
          for (final g in m['models'] as List)
            ModelOption(
              name: g['name'] as String,
              from: g['from'] as int,
              to: g['to'] as int?,
              engines: [
                for (final e in g['engines'] as List)
                  EngineOption(name: e[0] as String, fuel: e[1] as String, kw: e[2] as int, hp: e[3] as int),
              ],
            ),
        ],
      ),
  ]);

  MakeOption? make(String name) {
    final n = normalizeSearch(name);
    for (final m in makes) {
      if (normalizeSearch(m.name) == n) return m;
    }
    return null;
  }

  ModelOption? model(String makeName, String modelName) {
    final n = normalizeSearch(modelName);
    for (final g in make(makeName)?.models ?? const <ModelOption>[]) {
      if (normalizeSearch(g.name) == n) return g;
    }
    return null;
  }

  /// Makes whose name contains [query] (case and diacritics ignored); all makes for an empty query.
  List<MakeOption> makesMatching(String query) {
    final q = normalizeSearch(query);
    return [for (final m in makes) if (normalizeSearch(m.name).contains(q)) m];
  }

  /// Model generations of [makeName] whose name contains [query].
  List<ModelOption> modelsMatching(String makeName, String query) {
    final q = normalizeSearch(query);
    return [
      for (final g in make(makeName)?.models ?? const <ModelOption>[])
        if (normalizeSearch(g.name).contains(q)) g,
    ];
  }

  /// Engines of the selected model matching [query] (name, kW or fuel).
  List<EngineOption> enginesMatching(String makeName, String modelName, String query) {
    final q = normalizeSearch(query);
    return [
      for (final e in model(makeName, modelName)?.engines ?? const <EngineOption>[])
        if (normalizeSearch('${e.label} ${e.fuelLabel}').contains(q)) e,
    ];
  }
}
