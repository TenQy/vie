import 'package:flutter/services.dart';

/// Formats numeric currency input with automatic thousands commas, at most
/// [maxIntegerDigits] integer digits, and at most [maxDecimalDigits] decimals.
class MoneyInputFormatter extends TextInputFormatter {
  final int maxIntegerDigits;
  final int maxDecimalDigits;

  const MoneyInputFormatter({
    this.maxIntegerDigits = 9,
    this.maxDecimalDigits = 2,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) return const TextEditingValue();

    // Keep digits and at most one decimal separator.
    final sanitized = _sanitize(raw);
    final parts = sanitized.split('.');
    var intPart = parts[0];
    final hasDot = parts.length > 1;
    var decPart = hasDot ? parts[1] : '';

    // Normalize leading zeros while keeping single "0" before decimals.
    intPart = intPart.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intPart.isEmpty && hasDot) intPart = '0';

    if (intPart.length > maxIntegerDigits) return oldValue;
    if (decPart.length > maxDecimalDigits) {
      decPart = decPart.substring(0, maxDecimalDigits);
    }

    final formattedInt = _addCommas(intPart);
    final result = hasDot ? '$formattedInt.$decPart' : formattedInt;

    // Preserve cursor position based on how many non-comma chars precede it.
    final rawOffset = newValue.selection.end.clamp(0, raw.length);
    final meaningfulBefore =
        _sanitize(raw.substring(0, rawOffset)).length;
    final newOffset = _offsetForMeaningfulCount(result, meaningfulBefore);

    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }

  String _sanitize(String input) {
    final buffer = StringBuffer();
    var seenDot = false;
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        buffer.write(ch);
      } else if (ch == '.' && !seenDot) {
        seenDot = true;
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

  String _addCommas(String digits) {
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

  int _offsetForMeaningfulCount(String formatted, int targetCount) {
    if (targetCount <= 0) return 0;
    var count = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted[i] != ',') count++;
      if (count >= targetCount) return i + 1;
    }
    return formatted.length;
  }
}
