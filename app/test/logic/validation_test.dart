import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/validation.dart';

void main() {
  group('US-01', () {
    test('invalid email "janez@"', () {
      expect(validateEmail('janez@'), 'Vnesite veljaven e-naslov');
      expect(validateEmail('janez@example.si'), isNull);
    });
    test('password at least 8 characters', () {
      expect(validatePassword('1234567'), isNotNull);
      expect(validatePassword('12345678'), isNull);
    });
  });

  group('US-02', () {
    test('valid vehicle from the spec', () {
      expect(validateMake('VW'), isNull);
      expect(validateModel('Golf IV'), isNull);
      expect(validateYear('2001', currentYear: 2026), isNull);
      expect(validateKm('214000'), isNull);
      expect(validateOptionalMoney('1800'), isNull);
    });
    test('empty model', () {
      expect(validateModel('  '), 'Vnesite model');
    });
    test('year out of range', () {
      expect(validateYear('1929', currentYear: 2026), isNotNull);
      expect(validateYear('1932', currentYear: 2026), isNull);
      expect(validateYear('2027', currentYear: 2026), isNotNull);
      expect(validateYear('abc', currentYear: 2026), isNotNull);
    });
    test('negative km or price', () {
      expect(validateKm('-1'), 'Kilometri ne smejo biti negativni');
      expect(validateOptionalMoney('-5'), 'Znesek ne sme biti negativen');
    });
    test('purchase price is optional and accepts decimal comma', () {
      expect(validateOptionalMoney(''), isNull);
      expect(parseDecimal('45,90'), 45.90);
    });
    test('too long make', () {
      expect(validateMake('x' * 41), 'Največ 40 znakov');
    });
  });

  group('US-03', () {
    final today = DateTime(2026, 12, 6, 15);
    test('date in the future is rejected', () {
      expect(validateServiceDate(DateTime(2026, 12, 7), today: today), 'Datum ne sme biti v prihodnosti');
    });
    test('today and past dates are fine', () {
      expect(validateServiceDate(DateTime(2026, 12, 6, 23), today: today), isNull);
      expect(validateServiceDate(DateTime(2025, 10, 6), today: today), isNull);
    });
    test('note up to 500 characters', () {
      expect(validateNote('a' * 500), isNull);
      expect(validateNote('a' * 501), isNotNull);
    });
  });

  test('US-05 delivery address required', () {
    expect(validateDeliveryAddress(' '), 'Naslov dostave je obvezen');
    expect(validateDeliveryAddress('Večna pot 113, Ljubljana'), isNull);
  });
}
