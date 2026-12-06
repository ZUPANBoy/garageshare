import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/slot_id.dart';

void main() {
  const h = OpeningHours(openDays: [1, 2, 3, 4, 5, 6], openHour: 9, closeHour: 19, slotMinutes: 60);
  final now = DateTime(2027, 1, 6, 12); // Wednesday

  test('spec example: Saturday 10:00 id', () {
    expect(slotId('w-skupnostna', DateTime(2027, 1, 9, 10)), 'w-skupnostna_20270109_1000');
  });

  test('future slot on an open day inside opening hours is bookable', () {
    expect(isBookableSlot(DateTime(2027, 1, 9, 10), h, now: now), isTrue);
    expect(isBookableSlot(DateTime(2027, 1, 9, 18), h, now: now), isTrue);
  });

  test('past slot is not bookable', () {
    expect(isBookableSlot(DateTime(2027, 1, 6, 10), h, now: now), isFalse);
    expect(isBookableSlot(DateTime(2027, 1, 6, 12), h, now: now), isFalse);
  });

  test('closed day, outside hours or not aligned is not bookable', () {
    expect(isBookableSlot(DateTime(2027, 1, 10, 10), h, now: now), isFalse); // Sunday
    expect(isBookableSlot(DateTime(2027, 1, 9, 8), h, now: now), isFalse);
    expect(isBookableSlot(DateTime(2027, 1, 9, 19), h, now: now), isFalse);
    expect(isBookableSlot(DateTime(2027, 1, 9, 10, 30), h, now: now), isFalse);
  });

  test('slots of a day', () {
    final s = slotsOfDay(DateTime(2027, 1, 9), h);
    expect(s, hasLength(10));
    expect(s.first, DateTime(2027, 1, 9, 9));
    expect(s.last, DateTime(2027, 1, 9, 18));
    expect(slotsOfDay(DateTime(2027, 1, 10), h), isEmpty);
  });

  test('90-minute slots end before closing', () {
    const h90 = OpeningHours(openDays: [6], openHour: 9, closeHour: 13, slotMinutes: 90);
    final s = slotsOfDay(DateTime(2027, 1, 9), h90);
    expect(s.map((t) => t.hour * 60 + t.minute), [540, 630]);
  });
}
