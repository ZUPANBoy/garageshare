// Form validation with the Slovenian messages from the spec (US-01, US-02, US-03).
// Every validator returns null when the input is valid, otherwise the error text.

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? input) {
  final s = (input ?? '').trim();
  if (!_emailRe.hasMatch(s)) return 'Vnesite veljaven e-naslov';
  return null;
}

String? validatePassword(String? input) {
  if ((input ?? '').length < 8) return 'Geslo mora imeti vsaj 8 znakov';
  return null;
}

/// Parses a decimal with either "," or "." as separator. Returns null for empty or invalid input.
double? parseDecimal(String? input) {
  final s = (input ?? '').trim().replaceAll(' ', '').replaceAll(',', '.');
  if (s.isEmpty) return null;
  return double.tryParse(s);
}

int? parseInt(String? input) {
  final s = (input ?? '').trim().replaceAll(' ', '').replaceAll('.', '');
  if (s.isEmpty) return null;
  return int.tryParse(s);
}

String? validateRequiredText(String? input, {required String emptyMessage, int maxLength = 40}) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return emptyMessage;
  if (s.length > maxLength) return 'Največ $maxLength znakov';
  return null;
}

String? validateMake(String? input) => validateRequiredText(input, emptyMessage: 'Vnesite znamko');

String? validateModel(String? input) => validateRequiredText(input, emptyMessage: 'Vnesite model');

String? validateEngine(String? input) {
  if ((input ?? '').trim().length > 60) return 'Največ 60 znakov';
  return null;
}

String? validateYear(String? input, {required int currentYear}) {
  final y = parseInt(input);
  if (y == null || y < 1950 || y > currentYear) {
    return 'Letnik mora biti med 1950 in $currentYear';
  }
  return null;
}

String? validateKm(String? input) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return 'Vnesite stanje kilometrov';
  final v = parseInt(s);
  if (v == null) return 'Vnesite celo število';
  if (v < 0) return 'Kilometri ne smejo biti negativni';
  return null;
}

/// Editing a vehicle: the odometer cannot go below its current value.
String? validateKmNotBelow(String? input, int minKm) {
  final v = parseInt(input);
  if (v != null && v < minKm) return 'Stanje ne sme biti manjše od $minKm km';
  return null;
}

/// Optional money field (purchase price, cost).
String? validateOptionalMoney(String? input) {
  final s = (input ?? '').trim();
  if (s.isEmpty) return null;
  final v = parseDecimal(s);
  if (v == null) return 'Vnesite število';
  if (v < 0) return 'Znesek ne sme biti negativen';
  return null;
}

String? validateServiceDate(DateTime? date, {required DateTime today}) {
  if (date == null) return 'Izberite datum';
  final d = DateTime(date.year, date.month, date.day);
  final t = DateTime(today.year, today.month, today.day);
  if (d.isAfter(t)) return 'Datum ne sme biti v prihodnosti';
  return null;
}

String? validateNote(String? input) {
  if ((input ?? '').length > 500) return 'Največ 500 znakov';
  return null;
}

String? validateDeliveryAddress(String? input) {
  if ((input ?? '').trim().isEmpty) return 'Naslov dostave je obvezen';
  return null;
}
