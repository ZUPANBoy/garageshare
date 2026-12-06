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
