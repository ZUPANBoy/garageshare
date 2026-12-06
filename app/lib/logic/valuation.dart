// A5: market value estimate with ordinary least squares
// price = b0 + b1 * year + b2 * km/1000, fitted on listings of the same make and model.

import 'dart:math' as math;

const int minListings = 6;

class ListingPoint {
  const ListingPoint({
    required this.year,
    required this.odometerKm,
    required this.priceEur,
    required this.listedOn,
  });
  final int year;
  final int odometerKm;
  final double priceEur;

  /// Data month, e.g. "2026-11".
  final String listedOn;
}

class Valuation {
  const Valuation({
    required this.value,
    required this.low,
    required this.high,
    required this.sigma,
    required this.listingCount,
    required this.dataMonth,
  });
  final double value;
  final double low;
  final double high;
  final double sigma;
  final int listingCount;
  final String dataMonth;
}

/// Normalizes make or model for matching: lower case, single inner spaces, trimmed.
String normalizeName(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

bool sameMakeModel(String make1, String model1, String make2, String model2) =>
    normalizeName(make1) == normalizeName(make2) &&
    normalizeName(model1) == normalizeName(model2);

/// Returns null when there are fewer than 6 listings or the fit is not possible (singular matrix).
Valuation? estimateValue({
  required int year,
  required int odometerKm,
  required List<ListingPoint> listings,
}) {
  final n = listings.length;
  if (n < minListings) return null;

  // Center the predictors for numerical stability; the fitted plane is the same.
  final ys = listings.map((l) => l.year.toDouble()).toList();
  final ks = listings.map((l) => l.odometerKm / 1000).toList();
  final ps = listings.map((l) => l.priceEur).toList();
  final my = ys.reduce((a, b) => a + b) / n;
  final mk = ks.reduce((a, b) => a + b) / n;
  final mp = ps.reduce((a, b) => a + b) / n;

  var syy = 0.0, skk = 0.0, syk = 0.0, syp = 0.0, skp = 0.0;
  for (var i = 0; i < n; i++) {
    final dy = ys[i] - my, dk = ks[i] - mk, dp = ps[i] - mp;
    syy += dy * dy;
    skk += dk * dk;
    syk += dy * dk;
    syp += dy * dp;
    skp += dk * dp;
  }

  final det = syy * skk - syk * syk;
  if (syy == 0 || skk == 0 || det.abs() <= 1e-9 * syy * skk) return null;

  final b1 = (syp * skk - skp * syk) / det;
  final b2 = (skp * syy - syp * syk) / det;
  final b0 = mp - b1 * my - b2 * mk;

  double predict(double y, double k) => b0 + b1 * y + b2 * k;

  var sse = 0.0;
  for (var i = 0; i < n; i++) {
    final e = ps[i] - predict(ys[i], ks[i]);
    sse += e * e;
  }
  final sigma = math.sqrt(sse / (n - 3));
  final v = math.max(0.0, predict(year.toDouble(), odometerKm / 1000));
  final dataMonth = listings.map((l) => l.listedOn).reduce((a, b) => a.compareTo(b) >= 0 ? a : b);

  return Valuation(
    value: v,
    low: math.max(0.0, v - sigma),
    high: v + sigma,
    sigma: sigma,
    listingCount: n,
    dataMonth: dataMonth,
  );
}
