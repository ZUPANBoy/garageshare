import 'package:cloud_firestore/cloud_firestore.dart';

import '../logic/rating.dart';
import '../logic/slot_id.dart';
import '../models/booking.dart';
import 'firestore_util.dart';

class SlotTakenException implements Exception {
  const SlotTakenException();
}

/// Workshops and bookings (US-06). One slot = one document `bookings/{workshopId}_{yyyyMMdd_HHmm}`.
class BookingRepository {
  BookingRepository(this.uid, [FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final String uid;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _bookings => _db.collection('bookings');

  Future<List<Workshop>> loadWorkshops() async {
    final s = await _db.collection('workshops').get();
    return s.docs.map((d) => Workshop.fromMap(d.id, decode(d.data()))).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Live bookings of a workshop (all users), to show occupied slots.
  Stream<List<Booking>> watchWorkshopBookings(String workshopId) => _bookings
      .where('workshopId', isEqualTo: workshopId)
      .snapshots()
      .map((s) => s.docs.map((d) => Booking.fromMap(d.id, decode(d.data()))).toList());

  /// Live bookings of the signed-in user.
  Stream<List<Booking>> watchMyBookings() =>
      _bookings.where('userId', isEqualTo: uid).snapshots().map((s) {
        final list = s.docs.map((d) => Booking.fromMap(d.id, decode(d.data()))).toList();
        list.sort((a, b) => a.startAt.compareTo(b.startAt));
        return list;
      });

  /// A2: in a transaction, fails with [SlotTakenException] when the slot document exists,
  /// otherwise creates it. Two concurrent requests: only the first commits.
  Future<void> book(String workshopId, DateTime start) {
    final ref = _bookings.doc(slotId(workshopId, start));
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) throw const SlotTakenException();
      tx.set(ref, {
        'userId': uid,
        'workshopId': workshopId,
        'startAt': Timestamp.fromDate(start),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Cancel: the owner deletes the document and the slot is free again.
  Future<void> cancel(String bookingId) => _bookings.doc(bookingId).delete();

  /// US-14: all workshop ratings as (workshopId, userId, stars). The collection is small.
  Stream<List<(String, String, int)>> watchRatings() =>
      _db.collection('workshopRatings').snapshots().map((s) => [
        for (final d in s.docs)
          (
            d.data()['workshopId'] as String? ?? '',
            d.data()['userId'] as String? ?? '',
            (d.data()['stars'] as num?)?.toInt() ?? 0,
          ),
      ]);

  /// Saves or replaces the user's rating of a workshop.
  Future<void> rate(String workshopId, int stars) =>
      _db.collection('workshopRatings').doc(ratingId(workshopId, uid)).set({
        'userId': uid,
        'workshopId': workshopId,
        'stars': stars,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
