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

  String get _remindersKey => 'reminders_$uid';
  String get _reminderStatesKey => 'reminderStates_$uid';

  Future<bool> loadRemindersEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_remindersKey) ?? false;

  Future<void> saveRemindersEnabled(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_remindersKey, on);

  Future<Map<String, String>> loadReminderStates() async {
    final raw = (await SharedPreferences.getInstance()).getString(_reminderStatesKey);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> saveReminderStates(Map<String, String> states) async =>
      (await SharedPreferences.getInstance()).setString(_reminderStatesKey, jsonEncode(states));
}
