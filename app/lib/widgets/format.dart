import 'package:intl/intl.dart';

final _eur = NumberFormat.currency(locale: 'sl_SI', symbol: '€', decimalDigits: 2);
final _int = NumberFormat.decimalPattern('sl_SI');

String eur(double v) => _eur.format(v);
String km(int v) => '${_int.format(v)} km';
String date(DateTime d) => DateFormat('d. M. yyyy', 'sl_SI').format(d);

/// "2026-11" -> "november 2026"
String dataMonth(String yyyyMm) {
  final parts = yyyyMm.split('-');
  if (parts.length != 2) return yyyyMm;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (y == null || m == null) return yyyyMm;
  return DateFormat('LLLL yyyy', 'sl_SI').format(DateTime(y, m));
}

String deliveryDays(int d) => d % 100 == 1 ? 'dostava v $d dnevu' : 'dostava v $d dneh';
