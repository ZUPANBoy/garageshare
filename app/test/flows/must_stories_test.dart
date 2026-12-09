// End-to-end flows of the Must stories on the real app with an in-memory Firestore.
// Each test names the Gherkin scenario from docs/SPECIFIKACIJA.md that it covers.

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/models/catalog.dart';
import 'package:garageshare/models/service_record.dart';
import 'package:garageshare/models/vehicle.dart';
import 'package:garageshare/repositories/garage_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';


Future<void> enterField(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextFormField, label), text);
}

void main() {
  group('US-01 Prijava', () {
    testWidgets('uspešna registracija: opens Domov', (tester) async {
      await pumpApp(tester, signedIn: false);
      await tester.enterText(find.byType(TextFormField).at(0), 'janez@example.si');
      await tester.enterText(find.byType(TextFormField).at(1), 'geslo1234');
      await tester.tap(find.text('Registracija'));
      await settle(tester);
      expect(find.text('Domov'), findsWidgets);
      expect(find.text('V garaži še ni vozil'), findsOneWidget);
    });

    testWidgets('odjava returns to Prijava', (tester) async {
      await pumpApp(tester);
      await goToTab(tester, 'Več');
      await tester.tap(find.text('Odjava'));
      await settle(tester);
      expect(find.text('Registracija'), findsOneWidget);
    });
  });

  group('US-02 Vozilo', () {
    testWidgets('dodajanje vozila: appears in Garaža with 214.000 km', (tester) async {
      final db = await pumpApp(tester, db: await seeded());
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Dodaj vozilo'));
      await settle(tester);
      await enterField(tester, 'Znamka', 'VW');
      await enterField(tester, 'Model', 'Golf IV');
      await enterField(tester, 'Letnik', '2001');
      await enterField(tester, 'Stanje kilometrov', '214000');
      await enterField(tester, 'Nakupna cena (neobvezno)', '1800');
      await tester.tap(find.text('Shrani'));
      await settle(tester);

      expect(find.text('VW Golf IV (2001)'), findsOneWidget);
      expect(textContaining('214.000 km'), findsWidgets);
      final docs = (await vehiclesOf(db).get()).docs;
      expect(docs, hasLength(1));
      expect(docs.single.data()['odometerKm'], 214000);
      expect(docs.single.data()['purchasePriceEur'], 1800);
    });

    testWidgets('neveljavni podatki: not saved, reason next to the field', (tester) async {
      final db = await pumpApp(tester, db: await seeded());
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Dodaj vozilo'));
      await settle(tester);
      await enterField(tester, 'Znamka', 'VW');
      await enterField(tester, 'Letnik', '1929');
      await enterField(tester, 'Stanje kilometrov', '-5');
      await enterField(tester, 'Nakupna cena (neobvezno)', '-1');
      await tester.tap(find.text('Shrani'));
      await settle(tester);

      expect(find.text('Vnesite model'), findsOneWidget);
      expect(textContaining('Letnik mora biti med 1930'), findsOneWidget);
      expect(find.text('Kilometri ne smejo biti negativni'), findsOneWidget);
      expect(find.text('Znesek ne sme biti negativen'), findsOneWidget);
      expect((await vehiclesOf(db).get()).docs, isEmpty);
    });

    testWidgets('brisanje vozila: gone with its log, not in garage totals', (tester) async {
      final db = await seeded();
      final golf = await addVehicle(db, price: 1800);
      await addRecord(db, golf, taskId: 't-olje', date: monthsAgo(3), km: 214000, cost: 45.90);
      await addRecord(db, golf, title: 'Zavore', date: monthsAgo(2), km: 214000, cost: 120);
      await addVehicle(db, make: 'Fiat', model: 'Punto', year: 2005, km: 150000, price: 1000);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      expect(textContaining('2.965,90'), findsOneWidget); // skupaj vloženo pred brisanjem

      await tester.tap(find.text('Izbriši').first);
      await settle(tester);
      expect(find.text('Izbriši vozilo?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Izbriši'));
      await settle(tester);

      expect(find.text('Vozilo izbrisano'), findsOneWidget);
      expect(textContaining('VW Golf IV'), findsNothing);
      expect((await vehiclesOf(db).doc(golf).get()).exists, isFalse);
      expect((await vehiclesOf(db).doc(golf).collection('services').get()).docs, isEmpty);
      expect(textContaining('1.000,00'), findsWidgets); // samo Punto
    });

    testWidgets('brisanje vozila: "Ne" keeps the vehicle', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Izbriši'));
      await settle(tester);
      await tester.tap(find.text('Ne'));
      await settle(tester);
      expect((await vehiclesOf(db).doc(vid).get()).exists, isTrue);
    });
  });

  group('US-03 Servisni dnevnik', () {
    testWidgets('nov zapis: appears in the log and raises km to 214.500', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db);
      await pumpApp(tester, db: db);
      await tester.tap(find.text('Servisni dnevnik'));
      await settle(tester);
      await tester.tap(find.text('Nov zapis'));
      await settle(tester);

      await tester.tap(find.text('Drugo (prosti vnos)'));
      await settle(tester);
      final oil = find.text('Menjava motornega olja').hitTestable();
      await tester.scrollUntilVisible(oil, -100, scrollable: find.byType(Scrollable).last); // "Drugo" is last, scroll up
      await tester.tap(oil);
      await settle(tester);
      await enterField(tester, 'Stanje kilometrov', '214500');
      await enterField(tester, 'Strošek (neobvezno)', '45,90');
      await tester.tap(find.text('Shrani'));
      await settle(tester);

      expect(find.text('Menjava motornega olja'), findsOneWidget);
      expect(textContaining('45,90'), findsWidgets);
      final v = await vehiclesOf(db).doc(vid).get();
      expect(v.data()!['odometerKm'], 214500);
      final s = await vehiclesOf(db).doc(vid).collection('services').get();
      expect(s.docs.single.data()['taskId'], 't-olje');
      expect(s.docs.single.data()['costEur'], 45.90);
    });

    test('vnos preteklega servisa: saved, km stays 228.000', () async {
      final db = FakeFirebaseFirestore();
      final vid = await addVehicle(db, km: 228000);
      final repo = GarageRepository(uid, db);
      final vehicle = Vehicle(id: vid, make: 'VW', model: 'Golf IV', year: 2001, odometerKm: 228000);
      await repo.addService(
        vehicle,
        ServiceRecord(id: '', taskId: 't-olje', title: 'Olje', date: monthsAgo(14), odometerKm: 214500),
      );
      expect((await vehiclesOf(db).doc(vid).get()).data()!['odometerKm'], 228000);
      expect((await vehiclesOf(db).doc(vid).collection('services').get()).docs, hasLength(1));
    });

    Future<FakeFirebaseFirestore> golfWithOilChange() async {
      final db = await seeded();
      final vid = await addVehicle(db, price: 1800);
      await addRecord(db, vid, taskId: 't-olje', title: 'Menjava motornega olja', date: monthsAgo(1), km: 214000, cost: 45.90);
      return db;
    }

    Future<void> openRecord(WidgetTester tester) async {
      await tester.tap(find.text('Servisni dnevnik'));
      await settle(tester);
      await tester.tap(find.text('Menjava motornega olja'));
      await settle(tester);
      expect(find.text('Uredi zapis'), findsOneWidget);
    }

    testWidgets('popravek zapisa: one record with 49,90 €, invested +4 €', (tester) async {
      final db = await pumpApp(tester, db: await golfWithOilChange());
      await openRecord(tester);
      expect(find.widgetWithText(TextFormField, '45,90'), findsOneWidget);
      await enterField(tester, 'Strošek (neobvezno)', '49,90');
      await tester.tap(find.text('Shrani'));
      await settle(tester);

      final vid = (await vehiclesOf(db).get()).docs.single.id;
      final s = await vehiclesOf(db).doc(vid).collection('services').get();
      expect(s.docs.single.data()['costEur'], 49.90);
      expect(s.docs.single.data()['taskId'], 't-olje');
      expect(textContaining('49,90'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      await goToTab(tester, 'Garaža');
      expect(textContaining('Vloženo: 1.849,90'), findsOneWidget); // 1800 + 49,90
    });

    testWidgets('popravek zapisa: higher km raises the odometer', (tester) async {
      final db = await pumpApp(tester, db: await golfWithOilChange());
      await openRecord(tester);
      await enterField(tester, 'Stanje kilometrov', '215000');
      await tester.tap(find.text('Shrani'));
      await settle(tester);
      expect((await vehiclesOf(db).get()).docs.single.data()['odometerKm'], 215000);
    });

    testWidgets('brisanje zapisa: gone from the log and from invested', (tester) async {
      final db = await pumpApp(tester, db: await golfWithOilChange());
      await openRecord(tester);
      await tester.tap(find.text('Izbriši'));
      await settle(tester);
      expect(find.text('Izbriši zapis?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Izbriši'));
      await settle(tester);

      expect(find.text('V dnevniku še ni zapisov'), findsOneWidget);
      final vid = (await vehiclesOf(db).get()).docs.single.id;
      expect((await vehiclesOf(db).doc(vid).collection('services').get()).docs, isEmpty);
      expect((await vehiclesOf(db).doc(vid).get()).data()!['odometerKm'], 214000);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      await goToTab(tester, 'Garaža');
      expect(textContaining('Vloženo: 1.800,00'), findsOneWidget);
    });
  });

  group('US-07 Priporočilo', () {
    final homeList = find.byType(Scrollable).hitTestable().first;
    testWidgets('zamuda: oil change on top with "Zamuda" and 2 months reason', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db, km: 220000);
      await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(14), km: 214500);
      await pumpApp(tester, db: db);

      final below = tester.getTopLeft(find.text('Kaj zamenjati naslednje')).dy;
      final first = tester
          .widgetList<ListTile>(find.byType(ListTile))
          .where((t) => t.title is Text && t.subtitle != null)
          .firstWhere((t) => tester.getTopLeft(find.byWidget(t)).dy > below);
      expect((first.title as Text).data, 'Menjava motornega olja');
      expect(find.text('Zamuda'), findsWidgets);
      expect(find.text('Mesečni interval je potekel pred 2 mesecema'), findsWidgets);
    });

    testWidgets('kmalu: "Kmalu" and "še 600 km"', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db, km: 228900);
      await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(1), km: 214500);
      await pumpApp(tester, db: db);
      expect(find.text('Kmalu'), findsWidgets);
      expect(textContaining('še 600 km'), findsWidgets);
    });

    testWidgets('ni podatkov: "Ni podatkov", "Dodaj zadnji servis", sorted after tasks with data',
        (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db, km: 220000);
      await addRecord(db, vid, taskId: 't-zrak', date: monthsAgo(2), km: 218000);
      await pumpApp(tester, db: db);
      expect(find.text('Ni podatkov'), findsNothing);
      await tester.scrollUntilVisible(textContaining('Pokaži vse').hitTestable(), 200, scrollable: homeList);
      await tester.tap(textContaining('Pokaži vse'));
      await settle(tester);

      expect(find.text('Ni podatkov'), findsWidgets);
      final yAir = tester.getTopLeft(find.text('Menjava zračnega filtra')).dy;
      final yOil = tester.getTopLeft(find.text('Menjava motornega olja')).dy;
      expect(yAir, lessThan(yOil));

      await tester.scrollUntilVisible(find.text('Menjava motornega olja').hitTestable(), 200, scrollable: homeList);
      await tester.tap(find.text('Menjava motornega olja'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Dodaj zadnji servis'), 300);
      await tester.tap(find.text('Dodaj zadnji servis'));
      await settle(tester);
      expect(find.text('Nov zapis'), findsOneWidget);
    });

    testWidgets('povzetek na začetnem zaslonu: at most 3 tasks', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db, km: 300000);
      for (final t in ['t-olje', 't-zavore', 't-zrak', 't-brisalci']) {
        await addRecord(db, vid, taskId: t, date: monthsAgo(50), km: 100000);
      }
      await pumpApp(tester, db: db);
      expect(find.text('Zamuda'), findsNWidgets(3));
      await tester.scrollUntilVisible(textContaining('Pokaži vse').hitTestable(), 200, scrollable: homeList);
      await tester.tap(textContaining('Pokaži vse'));
      await settle(tester);
      expect(find.text('Zamuda'), findsNWidgets(4));
      expect(find.text('Pokaži manj'), findsOneWidget);
    });

    testWidgets('opravila brez stanja: interval, no state, cards Drugo and Udobje in videz', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db, km: 220000);
      await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(14), km: 214500);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Opravila');
      expect(find.text('Menjava motornega olja'), findsOneWidget);
      expect(find.text('vsakih 15.000 km ali 12 mesecev'), findsWidgets);
      expect(find.text('Zamuda'), findsNothing);
      await tester.scrollUntilVisible(find.text('Udobje in videz'), 300);
      expect(find.text('Drugo'), findsOneWidget);
    });
  });

  group('US-04 Vodič po opravilu', () {
    testWidgets('prikaz opravila: steps, tools, compatible parts with offers and prices', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Opravila');
      await tester.tap(find.text('Menjava sprednjih zavornih ploščic'));
      await settle(tester);

      expect(find.text('Koraki'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Deli'), 300);
      expect(find.text('Orodje'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sprednje zavorne ploščice (komplet)'), 300);
      for (final price in ['34,90', '38,50', '41,50']) {
        await tester.scrollUntilVisible(textContaining(price), 200);
      }
    });

    testWidgets('ni združljivih delov: message and no "V košarico"', (tester) async {
      final db = await seeded();
      await db.collection('tasks').doc('t-test').set({
        'name': 'Testno opravilo',
        'intervalKm': 10000,
        'intervalMonths': 12,
        'steps': ['Korak'],
        'tools': ['Ključ'],
        'compatible': ['*'],
        'partNumbers': ['OF-320D'],
      });
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Opravila');
      await tester.scrollUntilVisible(find.text('Testno opravilo'), 300);
      await tester.tap(find.text('Testno opravilo'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Za vaše vozilo ni združljivih delov'), 300);
      expect(find.byTooltip('V košarico'), findsNothing);
    });
  });

  group('US-08 Iskanje delov', () {
    testWidgets('iskanje po besedilu: "ploscice" finds "ploščice", offers sorted by price', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Deli');
      await tester.enterText(find.byType(TextField), 'SPREDNJE ZAVORNE PLOSCICE');
      await settle(tester);

      final prices = tester
          .widgetList<ListTile>(find.byType(ListTile))
          .where((t) => (t.title as Text).data == 'Sprednje zavorne ploščice (komplet)')
          .toList();
      expect(prices, hasLength(3));
      expect(textContaining('MotoPart (demo) · dostava v 4 dneh'), findsOneWidget);
      expect(textContaining('AvtoDeli (demo) · dostava v 2 dneh'), findsOneWidget);
      expect(textContaining('AutoShop (demo) · dostava v 1 dnevu'), findsOneWidget);
      final y1 = tester.getTopLeft(textContaining('34,90')).dy;
      final y2 = tester.getTopLeft(textContaining('38,50')).dy;
      final y3 = tester.getTopLeft(textContaining('41,50')).dy;
      expect(y1, lessThan(y2));
      expect(y2, lessThan(y3));
    });

    testWidgets('samo za moje vozilo: only compatible parts', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Deli');
      await tester.enterText(find.byType(TextField), 'filter');
      await settle(tester);
      expect(textContaining('11,20'), findsOneWidget); // BMW oil filter
      await tester.tap(find.text('Samo za moje vozilo'));
      await settle(tester);
      expect(textContaining('11,20'), findsNothing);
      expect(find.text('Oljni filter'), findsWidgets); // only the Golf offers are left
      expect(find.text('Zračni filter'), findsWidgets);
    });

    testWidgets('iskanje po kategoriji: only Olja, query applies inside, tap again clears', (tester) async {
      await pumpApp(tester, db: await seeded());
      await goToTab(tester, 'Deli');
      final olja = find.widgetWithText(FilterChip, 'Olja').hitTestable();
      await tester.scrollUntilVisible(olja, 100,
          scrollable: find.ancestor(of: find.byType(FilterChip).first, matching: find.byType(Scrollable)));
      await tester.tap(olja);
      await settle(tester);
      expect(find.text('Oljni filter'), findsNothing);
      expect(find.text('Olje za menjalnik 75W-90, 1 L'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'filter');
      await settle(tester);
      expect(find.text('Ni zadetkov v kategoriji »Olja«'), findsOneWidget);
      await tester.tap(olja);
      await settle(tester);
      expect(find.text('Oljni filter'), findsWidgets);
    });

    testWidgets('ni zadetkov', (tester) async {
      await pumpApp(tester, db: await seeded());
      await goToTab(tester, 'Deli');
      await tester.enterText(find.byType(TextField), 'xyz');
      await settle(tester);
      expect(find.text('Ni zadetkov za »xyz«'), findsOneWidget);
    });
  });

  group('US-05 Košarica in naročilo', () {
    Future<void> addTwoItemsAndOpenCart(WidgetTester tester) async {
      await goToTab(tester, 'Deli');
      await tester.enterText(find.byType(TextField), 'AD-OIL-5W30');
      await settle(tester);
      await tester.tap(find.byTooltip('V košarico').first); // 39,90
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'AD-OF-001');
      await settle(tester);
      await tester.tap(find.byTooltip('V košarico').first); // 8,50
      await settle(tester);
      await tester.tap(find.byTooltip('Košarica').first);
      await settle(tester);
    }

    testWidgets('oddaja naročila: status placed, vehicle, empty cart, total with VAT', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db);
      await pumpApp(tester, db: db);
      await addTwoItemsAndOpenCart(tester);

      expect(textContaining('48,40'), findsOneWidget);
      expect(textContaining('od tega 22 % DDV: 8,73'), findsOneWidget);
      await tester.tap(find.text('Naprej'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Večna pot 113, Ljubljana');
      await tester.tap(find.text('Oddaj naročilo'));
      await settle(tester);

      expect(find.text('Naročilo oddano'), findsOneWidget);
      expect(textContaining('48,40'), findsWidgets);
      final orders = (await db.collection('orders').get()).docs;
      expect(orders, hasLength(1));
      final o = orders.single.data();
      expect(o['status'], 'placed');
      expect(o['vehicleId'], vid);
      expect(o['userId'], uid);
      expect(o['totalEur'], 48.40);
      expect(o['vatEur'], 8.73);
      expect((o['items'] as List), hasLength(2));

      await tester.tap(find.text('V redu'));
      await settle(tester);
      expect(find.text('Moja naročila'), findsOneWidget);
      expect(find.text('oddano'), findsOneWidget);
      expect(find.byTooltip('Košarica'), findsNothing);
    });

    testWidgets('prazen naslov: not placed, "Naslov dostave je obvezen"', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await addTwoItemsAndOpenCart(tester);
      await tester.tap(find.text('Naprej'));
      await settle(tester);
      await tester.tap(find.text('Oddaj naročilo'));
      await settle(tester);
      expect(find.text('Naslov dostave je obvezen'), findsOneWidget);
      expect((await db.collection('orders').get()).docs, isEmpty);
    });

    testWidgets('prazna košarica: "Košarica je prazna"', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await tester.tap(find.byTooltip('Košarica'));
      await settle(tester);
      expect(find.text('Košarica je prazna'), findsOneWidget);
      expect(find.text('Naprej'), findsNothing);
    });

    testWidgets('artikel ni na zalogi: "Ni na zalogi" and cannot be added', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Deli');
      await tester.enterText(find.byType(TextField), 'zobatega jermena');
      await settle(tester);
      expect(textContaining('Ni na zalogi'), findsOneWidget);
      expect(find.byTooltip('V košarico'), findsNothing);
    });
  });

  group('US-09 Tržna vrednost', () {
    testWidgets('ocena vrednosti: value, range, listing count, data month, labelled "Ocena"', (tester) async {
      final db = await seeded();
      await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Vrednost vozila'));
      await settle(tester);
      expect(find.text('Ocena'), findsOneWidget);
      expect(textContaining('Razpon:'), findsOneWidget);
      expect(textContaining('Na podlagi 12 oglasov, podatki za november 2026'), findsOneWidget);
    });

    testWidgets('premalo tržnih podatkov: message and no number', (tester) async {
      final db = await seeded();
      await addVehicle(db, make: 'Fiat', model: 'Punto', year: 2005, km: 150000);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Vrednost vozila'));
      await settle(tester);
      expect(find.text('Za to vozilo ni dovolj tržnih podatkov'), findsOneWidget);
      expect(find.text('Ocena'), findsNothing);
    });

    testWidgets('sprememba kilometrov: estimate recomputed with new km', (tester) async {
      final db = await seeded();
      final vid = await addVehicle(db);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Vrednost vozila'));
      await settle(tester);
      final before = tester.widget<Text>(find.byWidgetPredicate(
          (w) => w is Text && w.style?.fontSize != null && (w.data ?? '').contains('€') && w.style!.fontSize! > 30)).data;
      await vehiclesOf(db).doc(vid).update({'odometerKm': 260000});
      await settle(tester);
      final after = tester.widget<Text>(find.byWidgetPredicate(
          (w) => w is Text && w.style?.fontSize != null && (w.data ?? '').contains('€') && w.style!.fontSize! > 30)).data;
      expect(after, isNot(before));
    });
  });

  group('US-10 Vloženi denar', () {
    Future<FakeFirebaseFirestore> golfWithCosts() async {
      final db = await seeded();
      final vid = await addVehicle(db, price: 1800);
      await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(3), km: 214000, cost: 45.90);
      await addRecord(db, vid, title: 'Zavore', date: monthsAgo(2), km: 214000, cost: 120);
      for (final (status, total) in [('placed', 48.40), ('cancelled', 100.0)]) {
        await db.collection('orders').add({
          'userId': uid,
          'vehicleId': vid,
          'items': [{'partId': 'p', 'name': 'x', 'qty': 1, 'unitPriceEur': total}],
          'totalEur': total,
          'vatEur': 0,
          'deliveryAddress': 'a',
          'status': status,
        });
      }
      return db;
    }

    testWidgets('vloženi denar za vozilo: 2.014,30 € (cancelled order not counted)', (tester) async {
      await pumpApp(tester, db: await golfWithCosts());
      await goToTab(tester, 'Garaža');
      await tester.tap(find.text('Vrednost vozila'));
      await settle(tester);
      expect(textContaining('2.014,30'), findsOneWidget);
    });

    testWidgets('vozilo brez ocene: "1 vozilo brez ocene", only valued vehicles in total', (tester) async {
      final db = await golfWithCosts();
      await addVehicle(db, make: 'Fiat', model: 'Punto', year: 2005, km: 150000, price: 1000);
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      expect(find.text('1 vozilo brez ocene'), findsOneWidget);
      expect(textContaining('3.014,30'), findsOneWidget); // skupaj vloženo
    });
  });

  testWidgets('US-12: order status change shows without manual refresh', (tester) async {
    final db = await seeded();
    final vid = await addVehicle(db);
    final ref = await db.collection('orders').add({
      'userId': uid,
      'vehicleId': vid,
      'items': [{'partId': 'p', 'name': 'Oljni filter', 'qty': 1, 'unitPriceEur': 8.5}],
      'totalEur': 8.5,
      'vatEur': 1.53,
      'deliveryAddress': 'a',
      'status': 'placed',
    });
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Več');
    await tester.tap(find.text('Moja naročila'));
    await settle(tester);
    expect(find.text('oddano'), findsOneWidget);
    await ref.update({'status': 'confirmed'});
    await settle(tester);
    expect(find.text('potrjeno'), findsOneWidget);
  });

  group('US-12 preklic naročila', () {
    Future<(FakeFirebaseFirestore, String)> withOrder(String status) async {
      final db = await seeded();
      final vid = await addVehicle(db, price: 1800);
      final ref = await db.collection('orders').add({
        'userId': uid,
        'vehicleId': vid,
        'items': [{'partId': 'p', 'name': 'Zavorne ploščice', 'qty': 1, 'unitPriceEur': 37.8}],
        'totalEur': 37.8,
        'vatEur': 6.82,
        'deliveryAddress': 'a',
        'status': status,
      });
      return (db, ref.id);
    }

    Future<void> openOrders(WidgetTester tester) async {
      await goToTab(tester, 'Več');
      await tester.tap(find.text('Moja naročila'));
      await settle(tester);
    }

    testWidgets('preklic oddanega naročila: cancelled, not counted as invested', (tester) async {
      final (db, id) = await withOrder('placed');
      await pumpApp(tester, db: db);
      await goToTab(tester, 'Garaža');
      expect(textContaining('Vloženo: 1.837,80'), findsOneWidget);
      await openOrders(tester);

      await tester.tap(find.text('Prekliči'));
      await settle(tester);
      expect(find.text('Prekliči naročilo?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Prekliči'));
      await settle(tester);

      expect((await db.collection('orders').doc(id).get()).data()!['status'], 'cancelled');
      expect(find.text('preklicano'), findsOneWidget);
      expect(find.text('Prekliči'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      await goToTab(tester, 'Garaža');
      expect(textContaining('Vloženo: 1.800,00'), findsOneWidget);
    });

    for (final status in ['confirmed', 'shipped', 'delivered']) {
      testWidgets('potrjenega naročila ni mogoče preklicati: $status', (tester) async {
        final (db, _) = await withOrder(status);
        await pumpApp(tester, db: db);
        await openOrders(tester);
        expect(find.text('Prekliči'), findsNothing);
      });
    }
  });

  test('Offer model exposes supplier delivery days', () {
    const p = Part(
      id: 'p', partNumber: 'n', name: 'x', sku: 's', category: 'c',
      priceEur: 1, supplierId: 's1', compatible: ['*'], inStock: true,
    );
    expect(const Offer(p, Supplier(id: 's1', name: 'S', deliveryDays: 2)).deliveryDays, 2);
  });
}
