import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_grouped_list.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

/// Returns distinct months containing transactions (plus current month), sorted ascending.
List<DateTime> availableFinanceMonths(
  List<TransactionEntity> transactions, {
  DateTime? now,
}) {
  final ref = now ?? DateTime.now();
  final set = <DateTime>{DateTime(ref.year, ref.month)};
  for (final tx in transactions) {
    set.add(DateTime(tx.occurredAt.year, tx.occurredAt.month));
  }
  final list = set.toList()..sort();
  return list;
}

/// Counts transactions per normalized `DateTime(year, month)` key.
Map<DateTime, int> transactionCountsByMonth(
  List<TransactionEntity> transactions,
) {
  final map = <DateTime, int>{};
  for (final tx in transactions) {
    final key = DateTime(tx.occurredAt.year, tx.occurredAt.month);
    map[key] = (map[key] ?? 0) + 1;
  }
  return map;
}

/// Reusable frosted month stepper (`< Diciembre 2026 v >`) bounded to real months.
class MonthStepperHeader extends StatelessWidget {
  final DateTime month;
  final bool canPrevious;
  final bool canNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onPickMonth;

  const MonthStepperHeader({
    super.key,
    required this.month,
    required this.canPrevious,
    required this.canNext,
    required this.onPrevious,
    required this.onNext,
    this.onPickMonth,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepperArrow(
          icon: LucideIcons.chevronLeft,
          enabled: canPrevious,
          onTap: onPrevious,
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPickMonth == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onPickMonth!();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateHelpers.formatMonthYear(month),
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextSoft,
                    ),
                  ),
                  if (onPickMonth != null) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      LucideIcons.chevronDown,
                      size: 14,
                      color: AppColors.iceTextMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        _StepperArrow(
          icon: LucideIcons.chevronRight,
          enabled: canNext,
          onTap: onNext,
        ),
      ],
    );
  }
}

class _StepperArrow extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepperArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onTap();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          icon,
          size: 19,
          color: enabled
              ? AppColors.iceTextSoft
              : AppColors.iceTextMuted.withValues(alpha: 0.28),
        ),
      ),
    );
  }
}

/// Frosted sheet to jump quickly to any month that has activity.
Future<DateTime?> showMonthPickerSheet(
  BuildContext context, {
  required List<DateTime> months,
  required DateTime selectedMonth,
  required Map<DateTime, int> countsByMonth,
}) {
  final desc = months.reversed.toList();
  return showIceBottomSheet<DateTime>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ir a un mes',
          style: AppTypography.titleLarge.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.48,
          ),
          child: SingleChildScrollView(
            child: IceGroupedList(
              dividerIndent: 16,
              children: [
                for (final m in desc)
                  _MonthRow(
                    month: m,
                    count: countsByMonth[m] ?? 0,
                    isSelected:
                        m.year == selectedMonth.year && m.month == selectedMonth.month,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(ctx).pop(m);
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MonthRow extends StatelessWidget {
  final DateTime month;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _MonthRow({
    required this.month,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: isSelected
            ? AppColors.iceBlue.withValues(alpha: 0.12)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                DateHelpers.formatMonthYear(month),
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 14.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.iceTextPrimary
                      : AppColors.iceTextSoft,
                ),
              ),
            ),
            Text(
              count == 0 ? 'Actual' : '$count mov.',
              style: AppTypography.labelSmall.copyWith(
                color: isSelected ? AppColors.iceBlue : AppColors.iceTextMuted,
                fontSize: 11.5,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              const Icon(LucideIcons.check, size: 16, color: AppColors.iceBlue),
            ],
          ],
        ),
      ),
    );
  }
}
