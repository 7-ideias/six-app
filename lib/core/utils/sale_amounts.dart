/// Unit prices arrive as JSON numbers. Use their decimal representation
/// before multiplying so that 1.005 closes at 1.01 on web and native.
class SaleAmounts {
  const SaleAmounts(this.roundItems);

  final bool roundItems;

  static BigInt _cents(BigInt amount, int scale) {
    if (scale <= 2) return amount * BigInt.from(10).pow(2 - scale);
    final divisor = BigInt.from(10).pow(scale - 2);
    final absolute = (amount.abs() + (divisor >> 1)) ~/ divisor;
    return amount.isNegative ? -absolute : absolute;
  }

  double total(Iterable<(num, int)> items) {
    var sum = BigInt.zero;
    var scale = 2;
    for (final (price, quantity) in items) {
      final parts = price.toString().toLowerCase().split('e');
      final digits = parts.first.split('.');
      final exponent = parts.length == 1 ? 0 : int.parse(parts.last);
      final places = (digits.length == 1 ? 0 : digits.last.length) - exponent;
      final amount = BigInt.parse(digits.join(), radix: 10) * BigInt.from(quantity);
      if (roundItems) {
        sum += _cents(amount, places);
      } else {
        if (places > scale) {
          sum *= BigInt.from(10).pow(places - scale);
          scale = places;
        }
        sum += amount * BigInt.from(10).pow(scale - places);
      }
    }
    return _cents(sum, scale).toDouble() / 100;
  }

  double subtotal(num price, int quantity) =>
      roundItems ? total([(price, quantity)]) : price.toDouble() * quantity;
}
