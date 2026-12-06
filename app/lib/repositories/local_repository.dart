import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';

/// Device-only data: selected vehicle and cart (not in Firestore).
class LocalRepository {
  LocalRepository(this.uid);
  final String uid;

  String get _selectedKey => 'selectedVehicle_$uid';
  String get _cartKey => 'cart_$uid';

  Future<String?> loadSelectedVehicleId() async =>
      (await SharedPreferences.getInstance()).getString(_selectedKey);

  Future<void> saveSelectedVehicleId(String id) async =>
      (await SharedPreferences.getInstance()).setString(_selectedKey, id);

  Future<List<CartItem>> loadCart() async {
    final raw = (await SharedPreferences.getInstance()).getString(_cartKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => CartItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCart(List<CartItem> items) async => (await SharedPreferences.getInstance())
      .setString(_cartKey, jsonEncode(items.map((i) => i.toJson()).toList()));
}
