import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/service_due.dart';

void main() {
  final today = DateTime(2026, 12, 6);

  group('A1 computeDue', () {
    test('spec example 1: 600 km left = KMALU', () {
      final r = computeDue(
        lastDate: DateTime(2026, 10, 1),
        lastKm: 214500,
        intervalKm: 15000,
        intervalMonths: 12,
        currentKm: 228900,
        today: today,
      );
      expect(r.status, DueStatus.soon);
      expect(r.urgency, closeTo(0.96, 0.001));
      expect(r.remainingKm, 600);
      expect(dueReason(r), contains('še 600 km'));
    });

    test('spec example 2: 14 months with 12-month interval = ZAMUDA, 2 months ago', () {
      final r = computeDue(
        lastDate: DateTime(2025, 10, 6),
        lastKm: 214500,
        intervalKm: 15000,
        intervalMonths: 12,
        currentKm: 220000,
        today: today,
      );
      expect(r.status, DueStatus.overdue);
      expect(r.timeRatio, closeTo(14 / 12, 0.01));
      expect(dueReason(r), 'Mesečni interval je potekel pred 2 mesecema');
    });

    test('no record = NI_PODATKOV', () {
      final r = computeDue(
        lastDate: null,
        lastKm: null,
        intervalKm: 15000,
        intervalMonths: 12,
        currentKm: 220000,
        today: today,
      );
      expect(r.status, DueStatus.noData);
      expect(r.urgency, isNull);
      expect(dueStatusLabel(r.status), 'Ni podatkov');
    });

    test('intervalKm 0 uses only the date', () {
      final r = computeDue(
        lastDate: DateTime(2026, 6, 6),
        lastKm: 0,
        intervalKm: 0,
        intervalMonths: 12,
        currentKm: 999999,
        today: today,
      );
      expect(r.kmRatio, isNull);
      expect(r.status, DueStatus.ok);
    });

    test('intervalMonths 0 uses only km', () {
      final r = computeDue(
        lastDate: DateTime(2000, 1, 1),
        lastKm: 100000,
        intervalKm: 60000,
        intervalMonths: 0,
        currentKm: 110000,
        today: today,
      );
      expect(r.timeRatio, isNull);
      expect(r.status, DueStatus.ok);
    });

    test('u >= 1 by km = ZAMUDA with km reason', () {
      final r = computeDue(
        lastDate: today,
        lastKm: 200000,
        intervalKm: 15000,
        intervalMonths: 12,
        currentKm: 216000,
        today: today,
      );
      expect(r.status, DueStatus.overdue);
      expect(dueReason(r), 'Kilometrski interval je prekoračen za 1.000 km');
    });
  });

  test('sortByUrgency: descending, no data last', () {
    const items = [
      ('a', DueResult.noData()),
      ('b', DueResult(status: DueStatus.ok, urgency: 0.3)),
      ('c', DueResult(status: DueStatus.overdue, urgency: 1.2)),
      ('d', DueResult(status: DueStatus.soon, urgency: 0.95)),
    ];
    final sorted = sortByUrgency(items, (i) => i.$2).map((i) => i.$1).toList();
    expect(sorted, ['c', 'd', 'b', 'a']);
  });
}
