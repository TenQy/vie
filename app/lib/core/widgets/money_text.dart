import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/privacy_mode_scope.dart';

/// Displays an integer-cent MXN amount with tabular figures and smaller, softer decimals.
class MoneyText extends StatelessWidget {
  final int cents;
  final TextStyle style;
  final bool showSign;
  final bool compactZeroDecimals;
  final bool masked;
  final String? prefix;

  const MoneyText(
    this.cents, {
    super.key,
    required this.style,
    this.showSign = false,
    this.compactZeroDecimals = false,
    this.masked = false,
    this.prefix,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style.copyWith(
      fontFeatures: AppTypography.tabular,
    );

    if (masked || PrivacyModeScope.isMasked(context)) {
      return Text(
        '${prefix ?? ''}\$••••',
        style: effectiveStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final isNegative = cents < 0;
    final abs = cents.abs();
    final pesos = abs ~/ 100;
    final rem = abs % 100;
    final formattedPesos = _withCommas(pesos.toString());
    final sign = isNegative ? '-' : (showSign && cents > 0 ? '+' : '');
    final showDecimals = !compactZeroDecimals || rem != 0;
    final decimalText = showDecimals ? '.${rem.toString().padLeft(2, '0')}' : '';
    final baseColor = effectiveStyle.color ?? AppColors.textPrimary;
    final decimalSize = (effectiveStyle.fontSize ?? 16) * 0.66;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${prefix ?? ''}$sign\$$formattedPesos',
            style: effectiveStyle,
          ),
          if (decimalText.isNotEmpty)
            TextSpan(
              text: decimalText,
              style: effectiveStyle.copyWith(
                fontSize: decimalSize,
                fontWeight: FontWeight.w500,
                color: baseColor.withValues(alpha: 0.6),
              ),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  static String _withCommas(String digits) {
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
