import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order.dart';
import 'firestore_util.dart';

class OrderRepository {
  OrderRepository(this.uid, [FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final String uid;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _orders => _db.collection('orders');

  /// The where clause on userId is required by firestore.rules.
  Stream<List<PartOrder>> watchOrders() =>
      _orders.where('userId', isEqualTo: uid).snapshots().map((s) {
        final list = s.docs.map((d) => PartOrder.fromMap(d.id, decode(d.data()))).toList();
        final far = DateTime(9999);
        list.sort((a, b) => (b.createdAt ?? far).compareTo(a.createdAt ?? far));
        return list;
      });

  /// Creates the order (status placed). Completes when the server confirms.
  Future<void> placeOrder(PartOrder order) =>
      _orders.doc().set({...order.toMap(), 'createdAt': FieldValue.serverTimestamp()});

  /// US-12: the rules allow only placed -> cancelled, and only the status field.
  Future<void> cancelOrder(String orderId) => _orders.doc(orderId).update({'status': 'cancelled'});
}
