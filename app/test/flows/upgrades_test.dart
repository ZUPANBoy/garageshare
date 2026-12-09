// S-07 cards "Udobje in videz" and "Drugo" open S-18 with a dropdown of tasks without intervals.

import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/l10n/lang.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

final visibleList = find.byType(Scrollable).hitTestable().first;

void main() {
  tearDown(() => Lang.current = AppLanguage.sl);

  Future<void> pick(WidgetTester tester, String group, String task) async {
    await tester.scrollUntilVisible(find.text(group), 300, scrollable: visibleList);
    await tester.tap(find.text(group));
    await settle(tester);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(task).last, 100, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text(task).last);
    await settle(tester);
  }

  testWidgets('projects: one card opens a dropdown, the chosen project shows a guide with parts', (tester) async {
    final db = await seeded();
    await addVehicle(db);
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Opravila');
    expect(find.text('Menjava zvočnikov'), findsNothing); // not listed one by one
    await pick(tester, 'Udobje in videz', 'Menjava zvočnikov');

    expect(find.text('Koraki'), findsOneWidget);
    expect(find.text('Zapiši v servisni dnevnik'), findsOneWidget);
    expect(find.text('Ni podatkov'), findsNothing); // no due state for projects
    await tester.scrollUntilVisible(find.text('Adapterji za zvočnike, VW Golf IV (par)'), 300,
        scrollable: visibleList);
    expect(find.text('Koaksialni zvočniki 16,5 cm (par)'), findsWidgets);
  });

  testWidgets('občasno popravilo: Drugo → Menjava vžigalnih svečk shows parts with offers', (tester) async {
    final db = await seeded();
    await addVehicle(db);
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Opravila');
    await pick(tester, 'Drugo', 'Menjava vžigalnih svečk');
    expect(find.text('Koraki'), findsOneWidget);
    expect(find.text('Ni podatkov'), findsNothing);
    await tester.scrollUntilVisible(find.text('Deli'), 300, scrollable: visibleList);
    await tester.drag(visibleList, const Offset(0, -300));
    await settle(tester);
    expect(find.byTooltip('V košarico'), findsWidgets);
  });

  testWidgets('projects are never recommended on Domov', (tester) async {
    final db = await seeded();
    await addVehicle(db);
    await pumpApp(tester, db: db);
    for (final name in ['Menjava zvočnikov', 'Vgradnja radia z Apple CarPlay / Android Auto', 'Prevleke in gretje sedežev']) {
      expect(find.text(name), findsNothing);
    }
  });

  testWidgets('English: Comfort & looks', (tester) async {
    final db = await seeded();
    await addVehicle(db);
    await pumpApp(tester, db: db, language: 'en');
    await goToTab(tester, 'Tasks');
    await pick(tester, 'Comfort & looks', 'Speaker upgrade');
    expect(find.text('Steps'), findsOneWidget);
  });
}
