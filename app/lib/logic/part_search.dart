// A6: part search over the cached catalog, in memory.

import 'compatibility.dart';

const _diacritics = {
  'č': 'c', 'ć': 'c', 'š': 's', 'ž': 'z', 'đ': 'd',
  'ä': 'a', 'ö': 'o', 'ü': 'u', 'ß': 'ss', 'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', 'á': 'a', 'à': 'a', 'í': 'i', 'ó': 'o', 'ô': 'o', 'ú': 'u', 'ç': 'c',
};

/// Lower case, without Slovenian (and common) diacritics, trimmed.
String normalizeSearch(String s) {
  final lower = s.trim().toLowerCase();
  final buf = StringBuffer();
  for (final ch in lower.split('')) {
    buf.write(_diacritics[ch] ?? ch);
  }
  return buf.toString();
}

/// The fields of a part that the search looks at.
class SearchablePart {
  const SearchablePart({
    required this.name,
    required this.sku,
    required this.partNumber,
    required this.category,
    required this.priceEur,
    required this.compatible,
    this.filterCategory,
  });
  final String name;
  final String sku;
  final String partNumber;
  final String category;
  final double priceEur;
  final List<String> compatible;
  /// The one category the S-16 chips filter on; [category] may hold both languages for the text search.
  final String? filterCategory;
}

/// Returns matching items sorted by price ascending.
/// An empty query returns the whole (filtered) catalog. With [category] only that category.
List<T> searchParts<T>({
  required Iterable<T> catalog,
  required SearchablePart Function(T) fields,
  required String query,
  String? category,
  String? vehicleLabel,
  bool onlyCompatible = false,
}) {
  final q = normalizeSearch(query);
  final c = category == null ? null : normalizeSearch(category);
  final result = <T>[];
  for (final item in catalog) {
    final f = fields(item);
    if (onlyCompatible && !isCompatible(f.compatible, vehicleLabel)) continue;
    if (c != null && normalizeSearch(f.filterCategory ?? f.category) != c) continue;
    if (q.isNotEmpty &&
        ![f.name, f.sku, f.partNumber, f.category].any((s) => normalizeSearch(s).contains(q))) {
      continue;
    }
    result.add(item);
  }
  result.sort((a, b) => fields(a).priceEur.compareTo(fields(b).priceEur));
  return result;
}
