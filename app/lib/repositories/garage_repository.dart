import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/service_record.dart';
import '../models/vehicle.dart';
import 'firestore_util.dart';

/// Vehicles and service records: users/{uid}/vehicles/{vehicleId}/services/{serviceId}.
///
/// Writes return a Future that completes when the server confirms. Offline, Firestore applies the
/// write to the local cache immediately (snapshots update at once) and syncs later, so callers
/// should not block the UI on these futures.
class GarageRepository {
  GarageRepository(this.uid, [FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _vehicles =>
      _db.collection('users').doc(uid).collection('vehicles');

  CollectionReference<Map<String, dynamic>> _services(String vehicleId) =>
      _vehicles.doc(vehicleId).collection('services');

  Stream<List<Vehicle>> watchVehicles() => _vehicles.snapshots().map((s) {
    final list = s.docs.map((d) => Vehicle.fromMap(d.id, decode(d.data()))).toList();
    // Pending server timestamps are null locally: keep those last.
    final far = DateTime(9999);
    list.sort((a, b) => (a.createdAt ?? far).compareTo(b.createdAt ?? far));
    return list;
  });

  /// Returns the new id right away and the server confirmation as [done].
  ({String id, Future<void> done}) addVehicle(Vehicle v) {
    final ref = _vehicles.doc();
    final done = ref.set({...v.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    return (id: ref.id, done: done);
  }

  /// Edits make, model, year, engine, odometer and price; cleared optional fields are removed.
  Future<void> updateVehicle(Vehicle v) => _vehicles.doc(v.id).update({
    ...v.toMap(),
    if ((v.engine ?? '').isEmpty) 'engine': FieldValue.delete(),
    if (v.purchasePriceEur == null) 'purchasePriceEur': FieldValue.delete(),
  });

  Stream<List<ServiceRecord>> watchServices(String vehicleId) =>
      _services(vehicleId).snapshots().map((s) {
        final list = s.docs.map((d) => ServiceRecord.fromMap(d.id, decode(d.data()))).toList();
        list.sort((a, b) => b.date.compareTo(a.date));
        return list;
      });

  /// Saves the record and raises the vehicle odometer to max(current, record km) in one batch.
  /// A past record with lower km never lowers the odometer.
  Future<void> addService(Vehicle vehicle, ServiceRecord record) {
    final batch = _db.batch();
    batch.set(_services(vehicle.id).doc(), record.toMap());
    if (record.odometerKm > vehicle.odometerKm) {
      batch.update(_vehicles.doc(vehicle.id), {'odometerKm': record.odometerKm});
    }
    return batch.commit();
  }

  /// Saves an edited record and raises the odometer the same way as [addService]. An edit never
  /// lowers the odometer: a typo is fixed by editing the record, then the vehicle (US-02, US-03).
  Future<void> updateService(Vehicle vehicle, ServiceRecord record) {
    final batch = _db.batch();
    batch.set(_services(vehicle.id).doc(record.id), record.toMap());
    if (record.odometerKm > vehicle.odometerKm) {
      batch.update(_vehicles.doc(vehicle.id), {'odometerKm': record.odometerKm});
    }
    return batch.commit();
  }

  Future<void> deleteService(String vehicleId, String serviceId) =>
      _services(vehicleId).doc(serviceId).delete();

  /// Deletes the vehicle together with its service log in one batch (Firestore does not delete
  /// subcollections with their parent). Offline, the record ids come from the local cache.
  Future<void> deleteVehicle(String vehicleId) async {
    final records = await _services(vehicleId).get();
    final batch = _db.batch();
    for (final d in records.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_vehicles.doc(vehicleId));
    await batch.commit();
  }
}
