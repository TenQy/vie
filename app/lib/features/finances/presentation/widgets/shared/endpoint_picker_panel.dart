import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import 'money_endpoint.dart';

/// Frosted tap-target field displaying the selected account or pocket.
class EndpointPickerField extends StatelessWidget {
  final String label;
  final MoneyEndpoint? value;
  final VoidCallback onTap;

  const EndpointPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  const SizedBox(height: 2),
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
              MoneyText(
                selected.balanceCents,
                compactZeroDecimals: true,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected.isCredit
                      ? AppColors.iceDebtAmber
                      : AppColors.iceTextSoft,
                ),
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

/// In-sheet frosted selector panel for picking an account or pocket endpoint.
class EndpointPickerPanel extends StatelessWidget {
  final String title;
  final List<MoneyEndpoint> options;
  final String? selectedKey;
  final ValueChanged<MoneyEndpoint> onSelect;
  final VoidCallback onBack;

  const EndpointPickerPanel({
    super.key,
    required this.title,
    required this.options,
    required this.selectedKey,
    required this.onSelect,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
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
        const SizedBox(height: 10),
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
              maxHeight: MediaQuery.sizeOf(context).height * 0.48,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final option = options[index];
                final isSelected = option.key == selectedKey;
                final tint = option.isCredit
                    ? AppColors.iceDebtAmber
                    : (option.isPocket ? AppColors.iceMint : AppColors.iceBlue);
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelect(option);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: isSelected
                          ? tint.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.035),
                      border: Border.all(
                        color: isSelected
                            ? tint.withValues(alpha: 0.45)
                            : AppColors.frostMist.withValues(alpha: 0.07),
                        width: isSelected ? 0.95 : 0.7,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          option.isCredit
                              ? LucideIcons.creditCard
                              : (option.isPocket
                                  ? LucideIcons.piggyBank
                                  : LucideIcons.wallet),
                          size: 16,
                          color: isSelected ? tint : AppColors.iceTextMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            option.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyLarge.copyWith(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColors.iceTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        MoneyText(
                          option.balanceCents,
                          compactZeroDecimals: true,
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tint,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
