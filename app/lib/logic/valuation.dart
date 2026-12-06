// A5: market value estimate with ordinary least squares
// price = b0 + b1 * year + b2 * km/1000 [+ b3 * kW], fitted on listings of the same make and model.
// When the vehicle's engine power is known and at least 7 listings have a similar engine
// (kW within ±30 %), the fit uses only those listings and adds the kW term; otherwise (or when
// that fit is singular) it falls back to year and km on all listings.

import 'dart:math' as math;

const int minListings = 6;

/// Listings count as a similar engine when their kW is within this share of the vehicle's kW.
const double similarKwShare = 0.3;

class ListingPoint {
  const ListingPoint({
    required this.year,
    required this.odometerKm,
    required this.priceEur,
    required this.listedOn,
    this.kw,
  });
  final int year;
  final int odometerKm;
  final double priceEur;

  /// Data month, e.g. "2026-11".
  final String listedOn;

  /// Engine power of the listed car, if known.
  final int? kw;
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
    normalizeName(make1) == normalizeName(make2) && normalizeName(model1) == normalizeName(model2);

/// Engine power from an engine label such as "1.4 16V 55 kW (75 hp)"; null when absent.
int? kwFromEngine(String? engine) {
  final m = RegExp(r'(\d+)\s*kW').firstMatch(engine ?? '');
  return m == null ? null : int.parse(m.group(1)!);
}

/// Returns null when there are fewer than 6 listings or the fit is not possible (singular matrix).
Valuation? estimateValue({
  required int year,
  required int odometerKm,
  required List<ListingPoint> listings,
  int? kw,
}) {
  if (listings.length < minListings) return null;

  // With a known kW, compare with listings of similar engines (kW within ±30 %).
  final similar = kw == null
      ? const <ListingPoint>[]
      : listings.where((l) => l.kw != null && (l.kw! - kw).abs() <= similarKwShare * kw).toList();
  final withKw = similar.length >= minListings + 1;
  if (withKw) listings = similar;
  final rows = [
    for (final l in listings)
      [l.year.toDouble(), l.odometerKm / 1000, if (withKw) l.kw!.toDouble()],
  ];
  final target = [year.toDouble(), odometerKm / 1000, if (withKw) kw!.toDouble()];
  final prices = listings.map((l) => l.priceEur).toList();

  final fit =
      _fit(rows, prices) ?? (withKw ? _fit([for (final r in rows) r.sublist(0, 2)], prices) : null);
  if (fit == null) return null;
  final x = target.sublist(0, fit.coefficients.length);

  final sigma = fit.sigma;
  final v = math.max(0.0, fit.predict(x));
  final n = listings.length;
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

class _Fit {
  _Fit(this.means, this.meanPrice, this.coefficients, this.sigma);
  final List<double> means;
  final double meanPrice;
  final List<double> coefficients;
  final double sigma;

  double predict(List<double> x) {
    var p = meanPrice;
    for (var j = 0; j < coefficients.length; j++) {
      p += coefficients[j] * (x[j] - means[j]);
    }
    return p;
  }
}

/// Ordinary least squares on centered predictors (normal equations, Gaussian elimination
/// with partial pivoting). Null when a predictor is constant or the system is singular.
_Fit? _fit(List<List<double>> rows, List<double> prices) {
  final n = rows.length, k = rows.first.length;
  if (n - k - 1 < 1) return null;
  final means = [for (var j = 0; j < k; j++) rows.map((r) => r[j]).reduce((a, b) => a + b) / n];
  final mp = prices.reduce((a, b) => a + b) / n;

  final a = List.generate(k, (_) => List.filled(k + 1, 0.0));
  for (var i = 0; i < n; i++) {
    final d = [for (var j = 0; j < k; j++) rows[i][j] - means[j]];
    final dp = prices[i] - mp;
    for (var r = 0; r < k; r++) {
      for (var c = 0; c < k; c++) {
        a[r][c] += d[r] * d[c];
      }
      a[r][k] += d[r] * dp;
    }
  }
  final diag = [for (var j = 0; j < k; j++) a[j][j]];
  if (diag.any((x) => x == 0)) return null;

  for (var col = 0; col < k; col++) {
    var pivot = col;
    for (var r = col + 1; r < k; r++) {
      if (a[r][col].abs() > a[pivot][col].abs()) pivot = r;
    }
    if (a[pivot][col].abs() <= 1e-9 * diag[col]) return null;
    final tmp = a[col];
    a[col] = a[pivot];
    a[pivot] = tmp;
    for (var r = 0; r < k; r++) {
      if (r == col) continue;
      final f = a[r][col] / a[col][col];
      for (var c = col; c <= k; c++) {
        a[r][c] -= f * a[col][c];
      }
    }
  }
  final b = [for (var j = 0; j < k; j++) a[j][k] / a[j][j]];

  final fit = _Fit(means, mp, b, 0);
  var sse = 0.0;
  for (var i = 0; i < n; i++) {
    final e = prices[i] - fit.predict(rows[i]);
    sse += e * e;
  }
  return _Fit(means, mp, b, math.sqrt(sse / (n - k - 1)));
}
