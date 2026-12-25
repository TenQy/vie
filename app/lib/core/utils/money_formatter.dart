/// Helpers to format and parse integer cents as MXN currency strings.
abstract final class MoneyFormatter {
  /// Formats [cents] as a currency string, e.g. `$1,234.56` or `$17`.
  ///
  /// When [compactZeroDecimals] is true and cents are exact pesos, omits `.00`.
  static String format(
    int cents, {
    bool compactZeroDecimals = false,
    bool showSign = false,
  }) {
    final isNegative = cents < 0;
    final absCents = cents.abs();
    final pesos = absCents ~/ 100;
    final remCents = absCents % 100;

    final pesosStr = _addThousandsSeparator(pesos.toString());
    final showDecimals = !compactZeroDecimals || remCents != 0;
    final decimals =
        showDecimals ? '.${remCents.toString().padLeft(2, '0')}' : '';

    final prefix = isNegative
        ? '-'
        : (showSign && cents > 0 ? '+' : '');
    return '$prefix\$$pesosStr$decimals';
  }

  /// Parses user input like `"1,234.56"`, `"17"`, `"8.5"`, or `"$20"` into cents.
  /// Returns `null` if invalid.
  static int? parseToCents(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.,-]'), '').trim();
    if (cleaned.isEmpty) return null;

    final normalized = cleaned.replaceAll(',', '');
    final value = double.tryParse(normalized);
    if (value == null || !value.isFinite) return null;

    return (value * 100).round();
  }

  /// Converts integer cents to an editable decimal string with thousands commas (no `$`).
  static String toEditableText(int cents) {
    if (cents == 0) return '';
    final abs = cents.abs();
    final pesos = _addThousandsSeparator((abs ~/ 100).toString());
    final rem = abs % 100;
    final sign = cents < 0 ? '-' : '';
    if (rem == 0) return '$sign$pesos';
    final remStr = rem.toString().padLeft(2, '0').replaceFirst(RegExp(r'0$'), '');
    return '$sign$pesos.$remStr';
  }

  static String _addThousandsSeparator(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && (remaining - 1) % 3 == 0) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }
}
