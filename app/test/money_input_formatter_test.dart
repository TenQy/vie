import 'package:app/core/utils/money_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = MoneyInputFormatter();

  TextEditingValue format(String text, {String old = ''}) {
    return formatter.formatEditUpdate(
      TextEditingValue(text: old, selection: TextSelection.collapsed(offset: old.length)),
      TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)),
    );
  }

  group('MoneyInputFormatter', () {
    test('inserts thousands commas automatically', () {
      expect(format('1234').text, '1,234');
      expect(format('1234567').text, '1,234,567');
      expect(format('1234567.89').text, '1,234,567.89');
    });

    test('limits decimals to 2 digits and rejects extra dots', () {
      expect(format('12.345').text, '12.34');
      expect(format('12.3.4').text, '12.34');
      expect(format('.5').text, '0.5');
    });

    test('enforces max integer digits limit', () {
      final prev = format('999999999');
      expect(prev.text, '999,999,999');
      expect(format('9999999991', old: prev.text).text, '999,999,999');
    });

    test('normalizes leading zeros cleanly', () {
      expect(format('007').text, '7');
      expect(format('0.50').text, '0.50');
      expect(format('').text, '');
    });
  });
}
