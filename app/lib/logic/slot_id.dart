// A2: workshop slots and the deterministic booking document id.

String _two(int n) => n.toString().padLeft(2, '0');

/// `<workshopId>_yyyyMMdd_HHmm`, e.g. w-skupnostna_20270109_1000.
String slotId(String workshopId, DateTime start) =>
    '${workshopId}_${start.year}${_two(start.month)}${_two(start.day)}_${_two(start.hour)}${_two(start.minute)}';

class OpeningHours {
  const OpeningHours({
    required this.openDays,
    required this.openHour,
    required this.closeHour,
    required this.slotMinutes,
  });

  /// ISO weekdays, 1 = Monday ... 7 = Sunday (same as DateTime.weekday).
  final List<int> openDays;
  final int openHour;
  final int closeHour;
  final int slotMinutes;
}

/// True when [start] is in the future, on an open day, inside opening hours and aligned to the
/// slot length.
bool isBookableSlot(DateTime start, OpeningHours h, {required DateTime now}) {
  if (!start.isAfter(now)) return false;
  if (!h.openDays.contains(start.weekday)) return false;
  if (h.slotMinutes <= 0) return false;
  final minutesFromOpen = (start.hour - h.openHour) * 60 + start.minute;
  if (minutesFromOpen < 0 || minutesFromOpen % h.slotMinutes != 0) return false;
  final endMinutes = start.hour * 60 + start.minute + h.slotMinutes;
  return endMinutes <= h.closeHour * 60;
}

/// All slot starts of [day] (past ones included; use [isBookableSlot] to tell them apart).
/// Empty when the workshop is closed that day.
List<DateTime> slotsOfDay(DateTime day, OpeningHours h) {
  if (!h.openDays.contains(day.weekday) || h.slotMinutes <= 0) return const [];
  final slots = <DateTime>[];
  var t = DateTime(day.year, day.month, day.day, h.openHour);
  final close = DateTime(day.year, day.month, day.day, h.closeHour);
  while (!t.add(Duration(minutes: h.slotMinutes)).isAfter(close)) {
    slots.add(t);
    t = t.add(Duration(minutes: h.slotMinutes));
  }
  return slots;
}
