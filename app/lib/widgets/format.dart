import 'package:intl/intl.dart';

import '../l10n/lang.dart';

// Number and date formats follow the app language (sl_SI or en_IE, both in EUR).

String eur(double v) =>
    NumberFormat.currency(locale: Lang.locale, symbol: '€', decimalDigits: 2).format(v);
String km(int v) => '${NumberFormat.decimalPattern(Lang.locale).format(v)} km';
String date(DateTime d) => DateFormat(tr('d. M. yyyy', 'd MMM yyyy'), Lang.locale).format(d);

/// "2026-11" -> "november 2026" / "November 2026"
String dataMonth(String yyyyMm) {
  final parts = yyyyMm.split('-');
  if (parts.length != 2) return yyyyMm;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (y == null || m == null) return yyyyMm;
  return DateFormat('LLLL yyyy', Lang.locale).format(DateTime(y, m));
}

String deliveryDays(int d) => tr(
  d % 100 == 1 ? 'dostava v $d dnevu' : 'dostava v $d dneh',
  d == 1 ? 'delivery in 1 day' : 'delivery in $d days',
);

/// Task interval: "vsakih 15.000 km ali 12 mesecev" / "every 15,000 km or 12 months"; empty without one.
String intervalText(int intervalKm, int intervalMonths) {
  final m = intervalMonths % 100;
  final months = m == 1 ? 'mesec' : m == 2 ? 'meseca' : (m == 3 || m == 4) ? 'mesece' : 'mesecev';
  final sl = [if (intervalKm > 0) km(intervalKm), if (intervalMonths > 0) '$intervalMonths $months'];
  final en = [if (intervalKm > 0) km(intervalKm), if (intervalMonths > 0) intervalMonths == 1 ? '1 month' : '$intervalMonths months'];
  if (sl.isEmpty) return '';
  return tr('vsakih ${sl.join(' ali ')}', 'every ${en.join(' or ')}');
}
