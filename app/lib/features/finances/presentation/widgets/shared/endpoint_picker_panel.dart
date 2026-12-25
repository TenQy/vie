import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../utils/finances_visuals.dart';
import 'money_endpoint.dart';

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
              _EndpointAmountText(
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

/// In-sheet grouped frosted selector panel using each account/pocket's real icon.
class EndpointPickerPanel extends StatelessWidget {
  final String title;
  final List<MoneyEndpoint> options;
  final String? selectedKey;
  final ValueChanged<MoneyEndpoint> onSelect;
  final VoidCallback onBack;
  final bool showCreditAvailable;

  const EndpointPickerPanel({
    super.key,
    required this.title,
    required this.options,
    required this.selectedKey,
    required this.onSelect,
    required this.onBack,
    this.showCreditAvailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<MoneyEndpoint>>{};
    for (final option in options) {
      grouped.putIfAbsent(option.groupLabel, () => []).add(option);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onBack();
              },
              tooltip: 'Volver',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: const Icon(
                LucideIcons.chevronLeft,
                size: 22,
                color: AppColors.iceTextSoft,
              ),
            ),
            const SizedBox(width: 4),
            Text(title, style: AppTypography.titleLarge.copyWith(fontSize: 20)),
          ],
        ),
        const SizedBox(height: 8),
        if (options.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'No hay cuentas disponibles para esta operación.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium,
            ),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.50,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in grouped.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 4,
                        top: 8,
                        bottom: 6,
                      ),
                      child: Text(
                        entry.key,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceTextMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    for (final option in entry.value)
                      Padding(
                        padding: EdgeInsets.only(
                          left: option.isPocket ? 16 : 0,
                          bottom: 7,
                        ),
                        child: _EndpointRow(
                          option: option,
                          isSelected: option.key == selectedKey,
                          showCreditAvailable: showCreditAvailable,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelect(option);
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _EndpointRow extends StatelessWidget {
  final MoneyEndpoint option;
  final bool isSelected;
  final bool showCreditAvailable;
  final VoidCallback onTap;

  const _EndpointRow({
    required this.option,
    required this.isSelected,
    required this.showCreditAvailable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = FinancesVisuals.parseColor(option.colorHex);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected
              ? tint.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: isSelected
                ? tint.withValues(alpha: 0.52)
                : AppColors.frostMist.withValues(alpha: 0.07),
            width: isSelected ? 0.95 : 0.7,
          ),
        ),
        child: Row(
          children: [
            Icon(
              FinancesVisuals.iconForKey(option.iconKey),
              size: 16,
              color: tint,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                option.shortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.iceTextPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _EndpointAmountText(
              endpoint: option,
              showCreditAvailable: showCreditAvailable,
            ),
          ],
        ),
      ),
    );
  }
}

class _EndpointAmountText extends StatelessWidget {
  final MoneyEndpoint endpoint;
  final bool showCreditAvailable;

  const _EndpointAmountText({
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
