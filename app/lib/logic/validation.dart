// Form validation with the Slovenian messages from the spec (US-01, US-02, US-03).
// Every validator returns null when the input is valid, otherwise the error text.

import '../l10n/lang.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? input) {
  final s = (input ?? '').trim();
  if (!_emailRe.hasMatch(s)) return tr('Vnesite veljaven e-naslov', 'Enter a valid email address');
  return null;
}

String? validatePassword(String? input) {
  if ((input ?? '').length < 8) return tr('Geslo mora imeti vsaj 8 znakov', 'Password must have at least 8 characters');
  return null;
}

/// Parses a decimal with either "," or "." as separator. Thousands separators are understood the way
/// the app shows money ("1.800" and "1.800,50" in Slovenian, "1,800" in English). Null when invalid.
double? parseDecimal(String? input) {
  var s = (input ?? '').trim().replaceAll(' ', '');
  if (s.isEmpty) return null;
  if (s.contains('.') && s.contains(',')) {
    // Both present: the last one is the decimal separator.
    s = s.replaceAll(s.lastIndexOf('.') > s.lastIndexOf(',') ? ',' : '.', '');
  } else if (RegExp(r'^[1-9]\d{0,2}([.,]\d{3})+$').hasMatch(s)) {
    s = s.replaceAll(RegExp('[.,]'), '');
  }
  return double.tryParse(s.replaceAll(',', '.'));
}

int? parseInt(String? input) {
  final s = (input ?? '').trim().replaceAll(' ', '').replaceAll('.', '');
  if (s.isEmpty) return null;
  return int.tryParse(s);
}

String? validateRequiredText(String? input, {required String emptyMessage, int maxLength = 40}) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return emptyMessage;
  if (s.length > maxLength) return tr('Največ $maxLength znakov', 'At most $maxLength characters');
  return null;
}

String? validateMake(String? input) => validateRequiredText(input, emptyMessage: tr('Vnesite znamko', 'Enter the make'));

String? validateModel(String? input) => validateRequiredText(input, emptyMessage: tr('Vnesite model', 'Enter the model'));

String? validateEngine(String? input) {
  if ((input ?? '').trim().length > 60) return tr('Največ 60 znakov', 'At most 60 characters');
  return null;
}

String? validateYear(String? input, {required int currentYear}) {
  final y = parseInt(input);
  if (y == null || y < 1930 || y > currentYear) {
    return tr('Letnik mora biti med 1930 in $currentYear', 'Year must be between 1930 and $currentYear');
  }
  return null;
}

String? validateKm(String? input) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return tr('Vnesite stanje kilometrov', 'Enter the odometer reading');
  final v = parseInt(s);
  if (v == null) return tr('Vnesite celo število', 'Enter a whole number');
  if (v < 0) return tr('Kilometri ne smejo biti negativni', 'Kilometres cannot be negative');
  return null;
}

/// Editing a vehicle: the odometer cannot go below the highest km in its service log.
String? validateKmNotBelow(String? input, int minKm) {
  final v = parseInt(input);
  if (v != null && v < minKm) return tr('Stanje ne sme biti manjše od $minKm km', 'Odometer cannot be lower than $minKm km');
  return null;
}

/// Optional money field (purchase price, cost).
String? validateOptionalMoney(String? input) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return null;
  final v = parseDecimal(s);
  if (v == null) return tr('Vnesite število', 'Enter a number');
  if (v < 0) return tr('Znesek ne sme biti negativen', 'Amount cannot be negative');
  return null;
}

String? validateServiceDate(DateTime? date, {required DateTime today}) {
  if (date == null) return tr('Izberite datum', 'Choose a date');
  final d = DateTime(date.year, date.month, date.day);
  final t = DateTime(today.year, today.month, today.day);
  if (d.isAfter(t)) return tr('Datum ne sme biti v prihodnosti', 'Date cannot be in the future');
  return null;
}

String? validateNote(String? input) {
  if ((input ?? '').length > 500) return tr('Največ 500 znakov', 'At most 500 characters');
  return null;
}

String? validateDeliveryAddress(String? input) {
  if ((input ?? '').trim().isEmpty) return tr('Naslov dostave je obvezen', 'Delivery address is required');
  return null;
}
