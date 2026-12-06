// US-02 vehicle picker (make -> model -> year -> engine), editing a vehicle, engine-specific
// big services in S-07, and the appearance setting in S-15.

import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/vehicle_catalog.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

/// The scrollable of the tab on screen (other tabs stay in the tree).
final visibleList = find.byType(Scrollable).hitTestable().first;

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> typeAndPick(WidgetTester tester, String label, String text, String option) async {
  await tester.tap(field(label));
  await tester.enterText(field(label), text);
  await settle(tester);
  await tester.tap(find.text(option).last);
  await settle(tester);
}

void main() {
  testWidgets('pick make, model and engine from the lists; engine saved with kW and KM', (tester) async {
    final db = await pumpApp(tester, db: await seeded());
    await goToTab(tester, 'Garaža');
    await tester.tap(find.text('Dodaj vozilo'));
    await settle(tester);

    await typeAndPick(tester, 'Znamka', 'vw', 'VW');
    await typeAndPick(tester, 'Model', 'golf', 'Golf IV');
    await tester.enterText(field('Letnik'), '2001');
    await typeAndPick(tester, 'Motor (neobvezno)', 'tdi 66', '1.9 TDI 66 kW (90 KM)');
    await tester.enterText(field('Stanje kilometrov'), '214000');
    await tester.tap(find.text('Shrani'));
    await settle(tester);

    final doc = (await vehiclesOf(db).get()).docs.single.data();
    expect(doc['make'], 'VW');
    expect(doc['model'], 'Golf IV');
    expect(doc['engine'], '1.9 TDI 66 kW (90 KM)');
    expect(textContaining('1.9 TDI 66 kW (90 KM)'), findsWidgets);

    // The 1.9 TDI gets the big services for its engine.
    await goToTab(tester, 'Opravila');
    expect(find.text('Mali servis'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Menjava zobatega jermena'), 300, scrollable: visibleList);
    expect(find.text('Veliki servis'), findsOneWidget);
    expect(find.text('Vnesite motor vozila'), findsNothing);
  });

  testWidgets('choosing another make clears model and engine; year outside the generation shows a hint',
      (tester) async {
    await pumpApp(tester, db: await seeded());
    await goToTab(tester, 'Garaža');
    await tester.tap(find.text('Dodaj vozilo'));
    await settle(tester);

    await typeAndPick(tester, 'Znamka', 'vw', 'VW');
    await typeAndPick(tester, 'Model', 'golf', 'Golf IV');
    await tester.enterText(field('Letnik'), '2010');
    await settle(tester);
    expect(find.text('Golf IV se je izdeloval 1997–2003'), findsOneWidget);

    await typeAndPick(tester, 'Znamka', 'sko', 'Škoda');
    expect(tester.widget<TextFormField>(field('Model')).controller!.text, isEmpty);
  });

  testWidgets('free text still works for a car that is not in the list', (tester) async {
    final db = await pumpApp(tester, db: await seeded());
    await goToTab(tester, 'Garaža');
    await tester.tap(find.text('Dodaj vozilo'));
    await settle(tester);
    await tester.enterText(field('Znamka'), 'Lada');
    await tester.enterText(field('Model'), 'Niva');
    await tester.enterText(field('Letnik'), '1995');
    await tester.enterText(field('Stanje kilometrov'), '150000');
    await tester.tap(find.text('Shrani'));
    await settle(tester);
    expect((await vehiclesOf(db).get()).docs.single.data()['model'], 'Niva');
  });

  testWidgets('without an engine the big services ask for it; editing the vehicle shows them',
      (tester) async {
    final db = await seeded();
    final vid = await addVehicle(db);
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Opravila');
    expect(find.text('Menjava zobatega jermena'), findsNothing);
    await tester.scrollUntilVisible(find.text('Vnesite motor vozila'), 300, scrollable: visibleList);
    await tester.ensureVisible(find.text('Vnesite motor vozila')); // fully above the navigation bar
    await settle(tester);
    await tester.tap(find.text('Vnesite motor vozila'));
    await settle(tester);

    expect(find.text('Uredi vozilo'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Znamka')).controller!.text, 'VW');
    await typeAndPick(tester, 'Motor (neobvezno)', '1.9 tdi', '1.9 TDI 81 kW (110 KM)');
    await tester.tap(find.text('Shrani'));
    await settle(tester);

    expect((await vehiclesOf(db).doc(vid).get()).data()!['engine'], '1.9 TDI 81 kW (110 KM)');
    await tester.scrollUntilVisible(find.text('Menjava zobatega jermena'), 300, scrollable: visibleList);
    await tester.scrollUntilVisible(
      find.text('Menjava sklopke in dvomasnega vztrajnika'), 300, scrollable: visibleList);
  });

  testWidgets('stanje km pod servisnim dnevnikom: not saved', (tester) async {
    final db = await seeded();
    final vid = await addVehicle(db, km: 220000);
    await addRecord(db, vid, date: monthsAgo(1), km: 214000);
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Garaža');
    await tester.tap(find.text('Uredi'));
    await settle(tester);
    await tester.enterText(field('Stanje kilometrov'), '200000');
    await tester.tap(find.text('Shrani'));
    await settle(tester);
    expect(find.text('Stanje ne sme biti manjše od 214000 km'), findsOneWidget);
    expect((await vehiclesOf(db).doc(vid).get()).data()!['odometerKm'], 220000);
  });

  testWidgets('editing may lower a mistyped odometer down to the service log', (tester) async {
    final db = await seeded();
    final vid = await addVehicle(db, km: 2140000);
    await addRecord(db, vid, date: monthsAgo(1), km: 214000);
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Garaža');
    await tester.tap(find.text('Uredi'));
    await settle(tester);
    await tester.enterText(field('Stanje kilometrov'), '214000');
    await tester.tap(find.text('Shrani'));
    await settle(tester);
    expect((await vehiclesOf(db).doc(vid).get()).data()!['odometerKm'], 214000);
  });

  testWidgets('Videz: switching to dark mode', (tester) async {
    await pumpApp(tester, db: await seeded());
    await goToTab(tester, 'Več');
    await tester.scrollUntilVisible(find.text('Temna'), 200);
    await tester.tap(find.text('Temna'));
    await settle(tester);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.text('Videz'))).brightness, Brightness.dark);
  });

  test('engine label format', () {
    const e = EngineOption(name: '2.0 TDI', fuel: 'D', kw: 103, hp: 140);
    expect(e.label, '2.0 TDI 103 kW (140 KM)');
    expect(e.fuelLabel, 'dizel');
  });
}
