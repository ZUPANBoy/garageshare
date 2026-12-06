// Test harness: the real app (repositories, view models, screens) on an in-memory Firestore.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/main.dart';
import 'package:garageshare/repositories/auth_repository.dart';
import 'package:garageshare/repositories/notification_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const uid = 'u1';

class FakeAuth implements AuthRepository {
  FakeAuth([this._current]);
  String? _current;
  final _changes = StreamController<String?>.broadcast();

  @override
  Stream<String?> uidChanges() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  String? get currentEmail => _current == null ? null : 'janez@example.si';

  @override
  Future<void> register(String email, String password) async => _set(uid);
  @override
  Future<void> signIn(String email, String password) async => _set(uid);
  @override
  Future<void> signOut() async => _set(null);

  void _set(String? v) {
    _current = v;
    _changes.add(v);
  }
}

class FakeNotifications implements NotificationRepository {
  FakeNotifications({this.grant = true});
  final bool grant;
  int permissionRequests = 0;
  final shown = <String>[];

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grant;
  }

  @override
  Future<bool> isPermitted() async => grant;

  @override
  Future<void> show(int id, String title, String body) async => shown.add('$title: $body');
}

/// Loads seed/katalog.json (catalog, suppliers, workshops, market listings) into [db].
Future<void> seedCatalog(FakeFirebaseFirestore db) async {
  final file = File('../seed/katalog.json');
  final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  for (final name in ['tasks', 'parts', 'suppliers', 'workshops', 'marketListings']) {
    for (final raw in (data[name] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(raw as Map);
      final id = m.remove('id') as String;
      await db.collection(name).doc(id).set(m);
    }
  }
}

/// An in-memory Firestore with the seed catalog loaded.
Future<FakeFirebaseFirestore> seeded() async {
  final db = FakeFirebaseFirestore();
  await seedCatalog(db);
  return db;
}

CollectionReference<Map<String, dynamic>> vehiclesOf(FirebaseFirestore db) =>
    db.collection('users').doc(uid).collection('vehicles');

Future<String> addVehicle(
  FirebaseFirestore db, {
  String make = 'VW',
  String model = 'Golf IV',
  int year = 2001,
  int km = 214000,
  double? price,
}) async {
  final ref = await vehiclesOf(db).add({
    'make': make,
    'model': model,
    'year': year,
    'odometerKm': km,
    'purchasePriceEur': ?price,
    'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
  });
  return ref.id;
}

Future<void> addRecord(
  FirebaseFirestore db,
  String vehicleId, {
  String? taskId,
  String title = 'Servis',
  required DateTime date,
  required int km,
  double? cost,
}) => vehiclesOf(db).doc(vehicleId).collection('services').add({
  'taskId': ?taskId,
  'title': title,
  'date': Timestamp.fromDate(date),
  'odometerKm': km,
  'costEur': ?cost,
});

DateTime monthsAgo(int months) {
  final now = DateTime.now();
  return DateTime(now.year, now.month - months, now.day, 12);
}

/// Pumps the whole app signed in as [uid] (or signed out) and waits for streams to settle.
Future<FakeFirebaseFirestore> pumpApp(
  WidgetTester tester, {
  FakeFirebaseFirestore? db,
  bool signedIn = true,
  Map<String, Object> prefs = const {},
  FakeNotifications? notifications,
  String? language = 'sl',
}) async {
  // Slovenian unless a test asks otherwise; language: null = nothing saved (first start).
  SharedPreferences.setMockInitialValues({'language': ?language, ...prefs});
  await initLocale();
  final store = db ?? FakeFirebaseFirestore();
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GarageShareApp(
    authRepository: FakeAuth(signedIn ? uid : null),
    db: store,
    notifications: notifications ?? FakeNotifications(),
  ));
  await settle(tester);
  return store;
}

/// Lets Firestore streams, futures and animations finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }
}

Future<void> goToTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await settle(tester);
}

/// Text in the given screen, ignoring non-breaking spaces from number formatting.
Finder textContaining(String s) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? w.textSpan?.toPlainText() ?? '').replaceAll(' ', ' ').contains(s),
);
