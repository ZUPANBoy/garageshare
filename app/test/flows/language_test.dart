// Language: English by default, Slovenian on request (S-15 "Language"), catalog texts in both.

import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/l10n/lang.dart';
import 'package:garageshare/logic/service_due.dart';
import 'package:garageshare/logic/validation.dart';
import 'package:garageshare/widgets/format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/harness.dart';

void main() {
  tearDown(() => Lang.current = AppLanguage.sl);

  testWidgets('first start: English navigation and English catalog texts', (tester) async {
    final db = await seeded();
    final vid = await addVehicle(db, km: 220000);
    await addRecord(db, vid, taskId: 't-olje', date: monthsAgo(14), km: 214500);
    await pumpApp(tester, db: db, language: null);

    for (final label in ['Home', 'Garage', 'Tasks', 'Parts', 'More']) {
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)), findsOneWidget);
    }
    expect(find.text('Overdue'), findsWidgets);
    expect(find.text('The time interval ran out 2 months ago'), findsWidgets);
    await goToTab(tester, 'Tasks');
    expect(find.text('Small service'), findsOneWidget);
    expect(find.text('Engine oil change'), findsOneWidget);
    expect(find.text('every 15,000 km or 12 months'), findsWidgets);

    await tester.tap(find.text('Engine oil change'));
    await settle(tester);
    expect(find.text('Steps'), findsOneWidget);
    expect(textContaining('Place a pan under the engine'), findsOneWidget);
  });

  testWidgets('switching to Slovenščina translates the app and is remembered', (tester) async {
    await pumpApp(tester, db: await seeded(), language: null);
    await goToTab(tester, 'More');
    await tester.tap(find.text('Slovenščina'));
    await settle(tester);

    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Domov')), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('language'), 'sl');

    await goToTab(tester, 'Več');
    await tester.tap(find.text('English'));
    await settle(tester);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Home')), findsOneWidget);
  });

  testWidgets('English form validation and number format', (tester) async {
    await pumpApp(tester, db: await seeded(), language: 'en');
    await goToTab(tester, 'Garage');
    await tester.tap(find.text('Add vehicle'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Year'), '1929');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter the make'), findsOneWidget);
    expect(find.text('Enter the model'), findsOneWidget);
    expect(find.text('Year must be between 1930 and ${DateTime.now().year}'), findsOneWidget);
  });

  test('helpers follow the language', () {
    Lang.current = AppLanguage.en;
    expect(tr('Garaža', 'Garage'), 'Garage');
    expect(validateModel(''), 'Enter the model');
    expect(km(214000), '214,000 km');
    expect(dueStatusLabel(DueStatus.soon), 'Soon');
    expect(deliveryDays(2), 'delivery in 2 days');
    Lang.current = AppLanguage.sl;
    expect(tr('Garaža', 'Garage'), 'Garaža');
    expect(validateModel(''), 'Vnesite model');
    expect(dueStatusLabel(DueStatus.soon), 'Kmalu');
  });
}
