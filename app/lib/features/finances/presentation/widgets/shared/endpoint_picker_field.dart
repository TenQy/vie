import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';

/// Frosted tap-target field displaying the selected account or pocket.
class EndpointPickerField extends StatelessWidget {
  final String label;
  final MoneyEndpoint? value;
  final VoidCallback onTap;
  final bool showCreditAvailable;

  const EndpointPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.showCreditAvailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value;
    final accent = selected == null
        ? AppColors.iceTextMuted
        : FinancesVisuals.parseColor(selected.colorHex);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.12),
            width: 0.85,
          ),
        ),
        child: Row(
          children: [
            if (selected != null) ...[
              Icon(
                FinancesVisuals.iconForKey(selected.iconKey),
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10.5,
                      color: AppColors.iceTextMuted,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    selected?.label ?? 'Seleccionar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: selected == null
                          ? AppColors.iceTextMuted
                          : AppColors.iceTextPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected != null) ...[
              const SizedBox(width: 8),
              EndpointAmountText(
                endpoint: selected,
                showCreditAvailable: showCreditAvailable,
              ),
            ],
            const SizedBox(width: 6),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: AppColors.iceTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Formatted balance or available credit text shared by picker rows and fields.
class EndpointAmountText extends StatelessWidget {
  final MoneyEndpoint endpoint;
  final bool showCreditAvailable;

  const EndpointAmountText({
    super.key,
    required this.endpoint,
    required this.showCreditAvailable,
  });

  @override
  Widget build(BuildContext context) {
    final useAvailable = showCreditAvailable &&
        endpoint.isCredit &&
        endpoint.creditLimitCents != null;
    final amount = useAvailable ? endpoint.availableCents : endpoint.balanceCents;
    final color = useAvailable
        ? (amount <= 0 ? AppColors.iceCoral : AppColors.iceTextSoft)
        : (endpoint.isCredit ? AppColors.iceDebtAmber : AppColors.iceTextSoft);

    return MoneyText(
      amount,
      prefix: useAvailable ? 'Disp. ' : '',
      compactZeroDecimals: true,
      style: AppTypography.labelSmall.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }
}
