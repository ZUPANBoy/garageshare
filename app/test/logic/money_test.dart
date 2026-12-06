import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/investment.dart';
import 'package:garageshare/logic/vat.dart';

void main() {
  group('A3 VAT', () {
    test('spec example: 39.90 + 8.50 = 48.40, VAT 8.73', () {
      final t = computeTotals([(1, 39.90), (1, 8.50)]);
      expect(t.totalEur, 48.40);
      expect(t.vatEur, 8.73);
    });

    test('quantities multiply', () {
      final t = computeTotals([(3, 1.20)]);
      expect(t.totalEur, 3.60);
    });

    test('empty cart = 0', () {
      final t = computeTotals([]);
      expect(t.totalEur, 0);
      expect(t.vatEur, 0);
    });
  });

  group('A4 investment', () {
    test('spec example: 1800 + 45.90 + 120 + 48.40 = 2014.30', () {
      final inv = computeInvested(
        purchasePriceEur: 1800,
        serviceCosts: [45.90, 120],
        orders: [(48.40, 'placed')],
      );
      expect(inv, 2014.30);
    });

    test('cancelled orders are not counted, empty values count as 0', () {
      final inv = computeInvested(
        purchasePriceEur: null,
        serviceCosts: [null, 10],
        orders: [(100, 'cancelled'), (5, 'delivered')],
      );
      expect(inv, 15);
    });

    test('spec example: garage totals', () {
      final t = computeGarageTotals([(2014.30, 2000), (5000, 3500)]);
      expect(t.garageValue, 5500);
      expect(t.garageInvested, 7014.30);
      expect(t.difference, -1514.30);
      expect(t.unvalued, 0);
    });

    test('vehicle without estimate is not in value and counted as unvalued', () {
      final t = computeGarageTotals([(1000, 2000), (500, null)]);
      expect(t.garageValue, 2000);
      expect(t.garageInvested, 1500);
      expect(t.unvalued, 1);
    });
  });
}
