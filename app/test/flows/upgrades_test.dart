// S-07 "Udobje in videz" / "Comfort & looks": DIY comfort and looks projects without intervals.

import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/l10n/lang.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

final visibleList = find.byType(Scrollable).hitTestable().first;

void main() {
  tearDown(() => Lang.current = AppLanguage.sl);

  testWidgets('projects are listed in their own section and open a guide with parts', (tester) async {
    final db = await seeded();
    await addVehicle(db);
    await pumpApp(tester, db: db);
    await goToTab(tester, 'Opravila');
    await tester.scrollUntilVisible(find.text('Udobje in videz'), 300, scrollable: visibleList);
    await tester.scrollUntilVisible(find.text('Menjava zvočnikov'), 300, scrollable: visibleList);
    await tester.ensureVisible(find.text('Menjava zvočnikov'));
    await settle(tester);
    await tester.tap(find.text('Menjava zvočnikov'));
    await settle(tester);

    expect(find.text('Koraki'), findsOneWidget);
    expect(find.text('Zapiši v servisni dnevnik'), findsOneWidget);
    expect(find.text('Ni podatkov'), findsNothing); // no due state for projects
    await tester.scrollUntilVisible(find.text('Adapterji za zvočnike, VW Golf IV (par)'), 300,
        scrollable: visibleList);
    expect(find.text('Koaksialni zvočniki 16,5 cm (par)'), findsWidgets);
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
    await tester.scrollUntilVisible(find.text('Comfort & looks'), 300, scrollable: visibleList);
    await tester.drag(visibleList, const Offset(0, -400));
    await settle(tester);
    expect(find.text('Speaker upgrade'), findsOneWidget);
  });
}
