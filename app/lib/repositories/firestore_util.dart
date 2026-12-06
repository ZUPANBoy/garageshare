import 'package:cloud_firestore/cloud_firestore.dart';

/// Converts Firestore Timestamps to DateTime so the models stay free of Firebase types.
Map<String, dynamic> decode(Map<String, dynamic>? data) {
  final out = <String, dynamic>{};
  (data ?? const {}).forEach((k, v) => out[k] = _decodeValue(v));
  return out;
}

dynamic _decodeValue(dynamic v) {
  if (v is Timestamp) return v.toDate();
  if (v is Map) return v.map((k, e) => MapEntry(k.toString(), _decodeValue(e)));
  if (v is List) return v.map(_decodeValue).toList();
  return v;
}
