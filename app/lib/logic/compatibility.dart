// Compatibility between catalog items (parts, tasks) and a vehicle.
// A vehicle label is "<make> <model>"; an item is compatible if `compatible` contains it or "*".

String vehicleLabel(String make, String model) => '${make.trim()} ${model.trim()}';

String _norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

bool isCompatible(List<String> compatible, String? label) {
  if (compatible.contains('*')) return true;
  if (label == null) return false;
  final l = _norm(label);
  return compatible.any((c) => _norm(c) == l);
}

/// A task limited to [engines] applies when the vehicle's engine starts with one of them,
/// e.g. "1.9 TDI" matches "1.9 TDI 66 kW (90 KM)". No limit = every engine.
bool engineMatches(List<String> engines, String? engine) {
  if (engines.isEmpty) return true;
  if (engine == null || engine.trim().isEmpty) return false;
  final e = _norm(engine);
  return engines.any((x) => e.startsWith(_norm(x)));
}
