// A3: total and VAT of an order. Catalog prices already include 22 % VAT.

const double vatRate = 0.22;

double round2(double x) => (x * 100).roundToDouble() / 100;

class OrderTotals {
  const OrderTotals(this.totalEur, this.vatEur);
  final double totalEur;
  final double vatEur;
}

/// [lines] are (qty, unitPriceEur incl. VAT).
OrderTotals computeTotals(Iterable<(int qty, double unitPriceEur)> lines) {
  var total = 0.0;
  for (final (qty, price) in lines) {
    total += qty * price;
  }
  total = round2(total);
  final vat = round2(total - total / (1 + vatRate));
  return OrderTotals(total, vat);
}
