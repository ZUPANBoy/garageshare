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
