import 'package:app/core/utils/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter', () {
    test('formats cents with thousands separator and decimals', () {
      expect(MoneyFormatter.format(0), '\$0.00');
      expect(MoneyFormatter.format(1700), '\$17.00');
      expect(MoneyFormatter.format(850), '\$8.50');
      expect(MoneyFormatter.format(1041472), '\$10,414.72');
      expect(MoneyFormatter.format(-250000), '-\$2,500.00');
      expect(MoneyFormatter.format(5463, showSign: true), '+\$54.63');
    });

    test('omits .00 when compactZeroDecimals is true', () {
      expect(
        MoneyFormatter.format(1700, compactZeroDecimals: true),
        '\$17',
      );
      expect(
        MoneyFormatter.format(850, compactZeroDecimals: true),
        '\$8.50',
      );
    });

    test('parses MXN strings into integer cents', () {
      expect(MoneyFormatter.parseToCents('17'), 1700);
      expect(MoneyFormatter.parseToCents('8.5'), 850);
      expect(MoneyFormatter.parseToCents('\$10,414.72'), 1041472);
      expect(MoneyFormatter.parseToCents('54.63'), 5463);
      expect(MoneyFormatter.parseToCents(''), isNull);
    });

    test('converts cents back to editable decimal text', () {
      expect(MoneyFormatter.toEditableText(0), '');
      expect(MoneyFormatter.toEditableText(1700), '17');
      expect(MoneyFormatter.toEditableText(850), '8.5');
      expect(MoneyFormatter.toEditableText(5463), '54.63');
      expect(MoneyFormatter.toEditableText(125000), '1,250');
      expect(MoneyFormatter.toEditableText(1041472), '10,414.72');
    });
  });
}
