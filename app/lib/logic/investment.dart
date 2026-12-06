// A4: money invested in a vehicle and totals for the garage.

import 'vat.dart' show round2;

/// invested = purchase price (or 0) + Σ service costs + Σ order totals that are not cancelled.
double computeInvested({
  double? purchasePriceEur,
  required Iterable<double?> serviceCosts,
  required Iterable<(double totalEur, String status)> orders,
}) {
  var sum = purchasePriceEur ?? 0;
  for (final c in serviceCosts) {
    sum += c ?? 0;
  }
  for (final (total, status) in orders) {
    if (status != 'cancelled') sum += total;
  }
  return round2(sum);
}

class GarageTotals {
  const GarageTotals({
    required this.garageValue,
    required this.garageInvested,
    required this.difference,
    required this.unvalued,
  });
  final double garageValue;
  final double garageInvested;
  final double difference;
  final int unvalued;
}

/// [vehicles] are (invested, estimated value or null).
GarageTotals computeGarageTotals(Iterable<(double invested, double? value)> vehicles) {
  var value = 0.0;
  var invested = 0.0;
  var unvalued = 0;
  for (final (inv, val) in vehicles) {
    invested += inv;
    if (val == null) {
      unvalued++;
    } else {
      value += val;
    }
  }
  value = round2(value);
  invested = round2(invested);
  return GarageTotals(
    garageValue: value,
    garageInvested: invested,
    difference: round2(value - invested),
    unvalued: unvalued,
  );
}
