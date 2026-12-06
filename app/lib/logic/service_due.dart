// A1: state of a service task and ordering of recommendations.
// Pure Dart, no Flutter or Firebase imports.

import 'dart:math' as math;

enum DueStatus { ok, soon, overdue, noData }

const double daysPerMonth = 30.4375;

class DueResult {
  const DueResult({
    required this.status,
    this.urgency,
    this.remainingKm,
    this.remainingDays,
    this.kmRatio,
    this.timeRatio,
  });

  const DueResult.noData() : this(status: DueStatus.noData);

  final DueStatus status;

  /// u = max of the available ratios; null when there is no record.
  final double? urgency;

  /// Δkm − (k − k0); null when the task has no km interval or no record.
  final int? remainingKm;

  /// Δmes · 30.4375 − elapsed days; null when the task has no month interval or no record.
  final int? remainingDays;

  final double? kmRatio;
  final double? timeRatio;

  /// True when the time ratio decides the urgency (used for the reason text).
  bool get timeDominates =>
      timeRatio != null && (kmRatio == null || timeRatio! >= kmRatio!);
}

/// Computes the state of one task.
///
/// [lastDate] and [lastKm] are from the latest record of the task (null = no record).
/// [currentKm] is the vehicle odometer, which is always the max of all known km.
DueResult computeDue({
  required DateTime? lastDate,
  required int? lastKm,
  required int intervalKm,
  required int intervalMonths,
  required int currentKm,
  required DateTime today,
}) {
  if (lastDate == null || lastKm == null) return const DueResult.noData();
  if (intervalKm <= 0 && intervalMonths <= 0) {
    return const DueResult(status: DueStatus.ok, urgency: 0);
  }

  double? kmRatio;
  int? remainingKm;
  if (intervalKm > 0) {
    final driven = math.max(0, currentKm - lastKm);
    kmRatio = driven / intervalKm;
    remainingKm = intervalKm - driven;
  }

  double? timeRatio;
  int? remainingDays;
  if (intervalMonths > 0) {
    final elapsedDays = math.max(0, _daysBetween(lastDate, today));
    final intervalDays = intervalMonths * daysPerMonth;
    timeRatio = elapsedDays / intervalDays;
    remainingDays = (intervalDays - elapsedDays).round();
  }

  final u = math.max(kmRatio ?? 0, timeRatio ?? 0);
  final status = u >= 1
      ? DueStatus.overdue
      : u >= 0.9
      ? DueStatus.soon
      : DueStatus.ok;

  return DueResult(
    status: status,
    urgency: u,
    remainingKm: remainingKm,
    remainingDays: remainingDays,
    kmRatio: kmRatio,
    timeRatio: timeRatio,
  );
}

int _daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// Sorts items by urgency descending; items without data go last.
List<T> sortByUrgency<T>(Iterable<T> items, DueResult Function(T) dueOf) {
  final list = items.toList();
  list.sort((a, b) {
    final ua = dueOf(a).urgency;
    final ub = dueOf(b).urgency;
    if (ua == null && ub == null) return 0;
    if (ua == null) return 1;
    if (ub == null) return -1;
    return ub.compareTo(ua);
  });
  return list;
}

/// Slovenian label of the state.
String dueStatusLabel(DueStatus s) => switch (s) {
  DueStatus.ok => 'OK',
  DueStatus.soon => 'Kmalu',
  DueStatus.overdue => 'Zamuda',
  DueStatus.noData => 'Ni podatkov',
};

/// Slovenian reason text shown next to the task.
String dueReason(DueResult r) {
  switch (r.status) {
    case DueStatus.noData:
      return 'Ni podatkov o zadnjem servisu';
    case DueStatus.overdue:
      if (r.timeDominates) {
        final months = ((-(r.remainingDays ?? 0)) / daysPerMonth).round();
        return months < 1
            ? 'Mesečni interval je ravnokar potekel'
            : 'Mesečni interval je potekel pred ${_monthsAgo(months)}';
      }
      return 'Kilometrski interval je prekoračen za ${_km(-(r.remainingKm ?? 0))}';
    case DueStatus.soon:
    case DueStatus.ok:
      final parts = <String>[];
      if (r.remainingKm != null) parts.add(_km(r.remainingKm!));
      if (r.remainingDays != null) parts.add(_days(r.remainingDays!));
      if (r.timeDominates) {
        return 'še ${parts.reversed.join(' ali ')}';
      }
      return 'še ${parts.join(' ali ')}';
  }
}

String _km(int km) => '${_thousands(km)} km';

String _thousands(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _days(int d) {
  final m = d % 100;
  if (m == 1) return '$d dan';
  if (m == 2) return '$d dneva';
  return '$d dni';
}

// Slovenian instrumental after "pred": 1 mesecem, 2 mesecema, 3+ meseci.
String _monthsAgo(int m) {
  final r = m % 100;
  if (r == 1) return '$m mesecem';
  if (r == 2) return '$m mesecema';
  return '$m meseci';
}
