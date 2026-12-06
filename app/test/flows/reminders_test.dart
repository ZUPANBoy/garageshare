// US-11 Opomniki z obvestili (Should).

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

Future<FakeFirebaseFirestore> overdueOil() async {
  final db = FakeFirebaseFirestore();
  await seedCatalog(db);
  final vid = await addVehicle(db, km: 220000);
  await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(14), km: 214500);
  return db;
}

void main() {
  testWidgets('permission is asked only when reminders are turned on', (tester) async {
    final n = FakeNotifications();
    await pumpApp(tester, db: await overdueOil(), notifications: n);
    expect(n.permissionRequests, 0);
    await goToTab(tester, 'Več');
    await tester.tap(find.text('Opomniki'));
    await settle(tester);
    expect(n.permissionRequests, 1);
    expect(find.text('Obvestilo, ko opravilo preide v stanje Kmalu ali Zamuda'), findsOneWidget);
  });

  testWidgets('with permission: a notification when a task becomes ZAMUDA', (tester) async {
    final n = FakeNotifications();
    await pumpApp(tester, db: await overdueOil(), notifications: n, prefs: {'reminders_$uid': true});
    expect(n.shown, ['Servis zamuja: Menjava olja in oljnega filtra (VW Golf IV)']);
    expect(find.text('Opomnik'), findsNothing);
  });

  testWidgets('uporabnik zavrne dovoljenje: reminder only in the app, app works normally', (tester) async {
    final n = FakeNotifications(grant: false);
    final db = FakeFirebaseFirestore();
    await seedCatalog(db);
    final vid = await addVehicle(db, km: 220000);
    await pumpApp(tester, db: db, notifications: n);

    await goToTab(tester, 'Več');
    await tester.tap(find.text('Opomniki'));
    await settle(tester);
    expect(textContaining('Obvestila niso dovoljena'), findsOneWidget);

    // The oil change becomes overdue (a past record is added).
    await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(14), km: 214500);
    await settle(tester);
    await goToTab(tester, 'Domov');
    expect(n.shown, isEmpty);
    expect(find.text('Opomnik'), findsOneWidget);
    expect(find.text('Menjava olja in oljnega filtra (VW Golf IV)'), findsOneWidget);

    await tester.tap(find.byTooltip('Zapri opomnik'));
    await settle(tester);
    expect(find.text('Opomnik'), findsNothing);
    await goToTab(tester, 'Opravila');
    expect(find.text('Zamuda'), findsOneWidget);
  });
}
