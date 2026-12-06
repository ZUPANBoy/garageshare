// US-06 Rezervacija delavnice (Should) and US-12 for bookings.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/slot_id.dart';
import 'package:garageshare/repositories/booking_repository.dart';
import 'package:garageshare/viewmodels/booking_view_model.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

Future<FakeFirebaseFirestore> seeded() async {
  final db = FakeFirebaseFirestore();
  await seedCatalog(db);
  return db;
}

Future<void> openSlotPicker(WidgetTester tester) async {
  await goToTab(tester, 'Več');
  await tester.tap(find.text('Delavnice'));
  await settle(tester);
  await tester.tap(find.text('Skupnostna delavnica (demo)'));
  await settle(tester);
  // Second open day, so that no slot of that day is in the past.
  await tester.tap(find.byType(ChoiceChip).at(1));
  await settle(tester);
}

void main() {
  testWidgets('uspešna rezervacija: confirmed, slot shown as taken for others, listed in Moje rezervacije',
      (tester) async {
    final db = await seeded();
    await pumpApp(tester, db: db);
    await openSlotPicker(tester);

    await tester.tap(find.text('Prosto').at(1)); // 10:00
    await settle(tester);
    await tester.tap(find.text('Rezerviraj 10:00'));
    await settle(tester);
    expect(find.text('Rezervacija potrjena'), findsOneWidget);

    final docs = (await db.collection('bookings').get()).docs;
    expect(docs, hasLength(1));
    final b = docs.single;
    final start = (b.data()['startAt'] as Timestamp).toDate();
    expect(b.id, slotId('w-skupnostna', start));
    expect(start.hour, 10);
    expect(b.data()['userId'], uid);

    await tester.tap(find.text('V redu'));
    await settle(tester);
    expect(find.text('Moje rezervacije'), findsOneWidget);
    expect(find.text('Skupnostna delavnica (demo)'), findsOneWidget);

    // Another user sees the slot as taken.
    final other = BookingViewModel(BookingRepository('u2', db));
    other.watchWorkshop('w-skupnostna');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    final w = (await BookingRepository('u2', db).loadWorkshops()).firstWhere((w) => w.id == 'w-skupnostna');
    final day = DateTime(start.year, start.month, start.day);
    expect(other.slots(w, day).firstWhere((s) => s.$1 == start).$2, SlotState.taken);
    other.dispose();

    // Cancel frees the slot.
    await tester.tap(find.text('Prekliči'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Prekliči'));
    await settle(tester);
    expect((await db.collection('bookings').get()).docs, isEmpty);
    expect(find.text('Ni rezervacij'), findsOneWidget);
  });

  testWidgets('occupied slot is shown as "Zasedeno" and cannot be selected', (tester) async {
    final db = await seeded();
    await pumpApp(tester, db: db);
    await openSlotPicker(tester);
    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip).at(1));
    expect(chip.selected, isTrue);

    // Find the date of the selected day from the first slot booked through the repository.
    final repo = BookingRepository('u2', db);
    final w = (await repo.loadWorkshops()).firstWhere((w) => w.id == 'w-skupnostna');
    final vm = BookingViewModel(repo);
    final day = vm.openDays(w)[1];
    vm.dispose();
    await repo.book('w-skupnostna', DateTime(day.year, day.month, day.day, 9));
    await settle(tester);

    expect(find.text('Zasedeno'), findsOneWidget);
    final taken = tester.widget<OutlinedButton>(
      find.ancestor(of: find.text('Zasedeno'), matching: find.byType(OutlinedButton)),
    );
    expect(taken.onPressed, isNull);
  });

  group('A2 with a fixed clock', () {
    final now = DateTime(2027, 1, 6, 12); // Wednesday noon
    final saturday10 = DateTime(2027, 1, 9, 10);

    Future<(BookingViewModel, BookingViewModel, FakeFirebaseFirestore)> twoUsers() async {
      final db = await seeded();
      final a = BookingViewModel(BookingRepository('alice', db), clock: () => now);
      final b = BookingViewModel(BookingRepository('bob', db), clock: () => now);
      await a.loadWorkshops();
      await b.loadWorkshops();
      return (a, b, db);
    }

    // The in-memory fake does not isolate transactions, so the race itself is covered by the
    // rules test (a second create on the same id is denied, tools/rules.test.mjs). Here: the
    // second request sees the existing document in the transaction and gets the message.
    test('istočasna rezervacija: only the first succeeds, second gets the message', () async {
      final (a, b, db) = await twoUsers();
      final w = a.workshopById('w-skupnostna')!;
      expect(await a.book(w, saturday10), isNull);
      expect(await b.book(w, saturday10), 'Termin je medtem že zaseden');
      final doc = await db.collection('bookings').doc('w-skupnostna_20270109_1000').get();
      expect(doc.data()!['userId'], 'alice');
    });

    test('termin v preteklosti: shown as past and cannot be booked', () async {
      final (a, _, db) = await twoUsers();
      final w = a.workshopById('w-skupnostna')!;
      final today = a.slots(w, DateTime(2027, 1, 6));
      expect(today.where((s) => s.$1.hour < 12).every((s) => s.$2 == SlotState.past), isTrue);
      expect(today.where((s) => s.$1.hour > 12).every((s) => s.$2 == SlotState.free), isTrue);
      expect(await a.book(w, DateTime(2027, 1, 6, 10)), 'Termina ni mogoče izbrati');
      expect((await db.collection('bookings').get()).docs, isEmpty);
    });

    test('closed days are not offered', () async {
      final (a, _, _) = await twoUsers();
      final w = a.workshopById('w-skupnostna')!;
      expect(a.openDays(w).any((d) => d.weekday == DateTime.sunday), isFalse);
    });
  });

  group('US-14 Ocena delavnice', ratingTests);
}

// US-14 Ocena delavnice (Could).
Future<void> openWorkshops(WidgetTester tester) async {
  await goToTab(tester, 'Več');
  await tester.tap(find.text('Delavnice'));
  await settle(tester);
}

Future<void> rateFirst(WidgetTester tester, int stars) async {
  // Workshops are sorted by name: "Samopostrežna garaža" before "Skupnostna delavnica".
  await tester.tap(find.text('Oceni').last);
  await settle(tester);
  await tester.tap(find.byTooltip('$stars od 5'));
  await settle(tester);
}

void ratingTests() {
  testWidgets('delavnica brez ocen: "Še ni ocen"', (tester) async {
    await pumpApp(tester, db: await seeded());
    await openWorkshops(tester);
    expect(textContaining('Še ni ocen'), findsNWidgets(2));
  });

  testWidgets('ocena delavnice: "4,0 ★ (1 ocena)"', (tester) async {
    final db = await seeded();
    await pumpApp(tester, db: db);
    await openWorkshops(tester);
    await rateFirst(tester, 4);
    expect(find.text('Hvala za oceno'), findsOneWidget);
    expect(textContaining('4,0 ★ (1 ocena)'), findsOneWidget);
    final doc = await db.collection('workshopRatings').doc('w-skupnostna_$uid').get();
    expect(doc.data()!['stars'], 4);
    expect(doc.data()!['userId'], uid);
  });

  testWidgets('ponovna ocena: only the new rating counts, average with other users', (tester) async {
    final db = await seeded();
    await db.collection('workshopRatings').doc('w-skupnostna_u2').set({'userId': 'u2', 'workshopId': 'w-skupnostna', 'stars': 5});
    await pumpApp(tester, db: db);
    await openWorkshops(tester);
    expect(textContaining('5,0 ★ (1 ocena)'), findsOneWidget);
    await rateFirst(tester, 4);
    expect(textContaining('4,5 ★ (2 oceni)'), findsOneWidget);
    await rateFirst(tester, 2);
    expect(textContaining('3,5 ★ (2 oceni)'), findsOneWidget);
    expect((await db.collection('workshopRatings').get()).docs, hasLength(2));
  });
}
