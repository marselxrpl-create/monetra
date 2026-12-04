/// Formatting helpers for rupiah amounts.
///
/// All money in Monetra is stored as an integer number of rupiah (no cents),
/// so formatting never needs floating point arithmetic.
class Money {
  const Money._();

  /// Symbol used by [format]. Updated from the user's settings.
  static String symbol = 'Rp';

  /// Largest amount accepted by the manual amount field.
  static const int maxInput = 999999999999;

  /// Groups digits with Indonesian thousand separators: `150000` -> `150.000`.
  static String group(int value) {
    final bool negative = value < 0;
    final String digits = value.abs().toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final int remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return negative ? '-${buffer.toString()}' : buffer.toString();
  }

  /// `150000` -> `Rp150.000`.
  static String format(int amount, {String? withSymbol}) {
    final String prefix = withSymbol ?? symbol;
    if (amount < 0) {
      return '-$prefix${group(amount.abs())}';
    }
    return '$prefix${group(amount)}';
  }

  /// Forces an explicit `+` for positive amounts (used in transaction lists).
  static String formatSigned(int amount) {
    if (amount > 0) return '+${format(amount)}';
    return format(amount);
  }

  /// Short label for chart axes: `1250000` -> `Rp1,2 jt`.
  static String compact(int amount) {
    final String prefix = symbol;
    final int value = amount.abs();
    final String sign = amount < 0 ? '-' : '';
    if (value >= 1000000000) {
      return '$sign$prefix${_decimal(value / 1000000000)} M';
    }
    if (value >= 1000000) {
      return '$sign$prefix${_decimal(value / 1000000)} jt';
    }
    if (value >= 1000) {
      return '$sign$prefix${_decimal(value / 1000)} rb';
    }
    return '$sign$prefix$value';
  }

  static String _decimal(double value) {
    final String text = value
        .toStringAsFixed(value >= 100 ? 0 : 1)
        .replaceAll('.', ',');
    return text.endsWith(',0') ? text.substring(0, text.length - 2) : text;
  }

  /// Parses user input such as `Rp 150.000` into `150000`.
  static int? parse(String raw) {
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    final int? value = int.tryParse(digits);
    if (value == null || value <= 0) return null;
    return value;
  }

  /// Plain grouped digits for a text field (no currency symbol).
  static String input(int value) => value <= 0 ? '' : group(value);
}
