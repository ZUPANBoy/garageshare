import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/valuation.dart';

ListingPoint exact(int year, int km) => ListingPoint(
  year: year,
  odometerKm: km,
  priceEur: 3200 + 190 * (year - 1998) - 7.5 * km / 1000,
  listedOn: '2026-11',
);

void main() {
  test('spec example (NFR-11): exact linear data gives 2165 within 1 %', () {
    final listings = [
      exact(1998, 250000),
      exact(1999, 180000),
      exact(2000, 230000),
      exact(2001, 160000),
      exact(2002, 210000),
      exact(2003, 140000),
      exact(2004, 190000),
    ];
    final v = estimateValue(year: 2001, odometerKm: 214000, listings: listings)!;
    expect(v.value, closeTo(2165, 2165 * 0.01));
    expect(v.sigma, closeTo(0, 1e-6));
    expect(v.listingCount, 7);
    expect(v.dataMonth, '2026-11');
  });

  test('fewer than 6 listings = not enough data', () {
    final listings = [for (var i = 0; i < 5; i++) exact(1998 + i, 150000 + i * 17000)];
    expect(estimateValue(year: 2001, odometerKm: 214000, listings: listings), isNull);
  });

  test('singular matrix (same year and km) = not enough data', () {
    final listings = [for (var i = 0; i < 8; i++) exact(2001, 200000)];
    expect(estimateValue(year: 2001, odometerKm: 214000, listings: listings), isNull);
  });

  test('noisy data: range is v ± sigma, lower bound at least 0, latest data month', () {
    final listings = [
      const ListingPoint(year: 1999, odometerKm: 145000, priceEur: 2300, listedOn: '2026-10'),
      const ListingPoint(year: 2000, odometerKm: 190000, priceEur: 2000, listedOn: '2026-11'),
      const ListingPoint(year: 2001, odometerKm: 210000, priceEur: 2250, listedOn: '2026-11'),
      const ListingPoint(year: 2002, odometerKm: 170000, priceEur: 2900, listedOn: '2026-09'),
      const ListingPoint(year: 2003, odometerKm: 230000, priceEur: 2600, listedOn: '2026-11'),
      const ListingPoint(year: 2001, odometerKm: 160000, priceEur: 2700, listedOn: '2026-11'),
      const ListingPoint(year: 1998, odometerKm: 260000, priceEur: 1500, listedOn: '2026-11'),
    ];
    final v = estimateValue(year: 2001, odometerKm: 214000, listings: listings)!;
    expect(v.sigma, greaterThan(0));
    expect(v.low, closeTo(v.value - v.sigma, 1e-9));
    expect(v.high, closeTo(v.value + v.sigma, 1e-9));
    expect(v.low, greaterThanOrEqualTo(0));
    expect(v.dataMonth, '2026-11');
  });

  test('value is never negative', () {
    final listings = [
      exact(1998, 250000),
      exact(1999, 180000),
      exact(2000, 230000),
      exact(2001, 160000),
      exact(2002, 210000),
      exact(2003, 140000),
    ];
    final v = estimateValue(year: 1960, odometerKm: 900000, listings: listings)!;
    expect(v.value, 0);
    expect(v.low, 0);
  });

  test('make and model match ignores case and extra spaces', () {
    expect(sameMakeModel(' vw ', 'golf  iv', 'VW', 'Golf IV'), isTrue);
    expect(sameMakeModel('VW', 'Golf V', 'VW', 'Golf IV'), isFalse);
  });
}
