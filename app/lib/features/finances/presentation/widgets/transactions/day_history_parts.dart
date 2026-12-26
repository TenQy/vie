import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

/// Horizontal scrollable date chip strip synced to [DayHistoryScreen]'s PageView.
class DayHistoryStrip extends StatelessWidget {
  final ScrollController controller;
  final List<DateTime> days;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const DayHistoryStrip({
    super.key,
    required this.controller,
    required this.days,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final day = days[index];
          final isSelected = index == selectedIndex;
          final weekday = DateHelpers.getDayName(day.weekday).substring(0, 3);
          return GestureDetector(
            onTap: () => onSelect(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: isSelected
                    ? AppColors.iceBlue.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.03),
                border: Border.all(
                  color: isSelected
                      ? AppColors.frostMist.withValues(alpha: 0.42)
                      : AppColors.frostMist.withValues(alpha: 0.07),
                  width: isSelected ? 0.9 : 0.7,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10,
                      color: isSelected
                          ? AppColors.iceBlue
                          : AppColors.iceTextMuted,
                    ),
                  ),
                  Text(
                    '${day.day}',
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextSoft,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Compact borderless 3-KPI strip (Gastos | Ingresos | Balance) for a single day.
class DayStatsStrip extends StatelessWidget {
  final List<TransactionEntity> items;

  const DayStatsStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    var expense = 0;
    var income = 0;
    for (final tx in items) {
      if (tx.type == TransactionType.expense) expense += tx.amountCents;
      if (tx.type == TransactionType.refund) expense -= tx.amountCents;
      if (tx.type == TransactionType.income) income += tx.amountCents;
    }
    if (expense < 0) expense = 0;
    final net = income - expense;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _StatCol(
              label: 'Gastos',
              cents: expense,
              prefix: expense > 0 ? '-' : '',
              color: expense > 0 ? AppColors.iceCoral : AppColors.iceTextSoft,
            ),
          ),
          _divider(),
          Expanded(
            child: _StatCol(
              label: 'Ingresos',
              cents: income,
              prefix: income > 0 ? '+' : '',
              color: income > 0 ? AppColors.iceEmerald : AppColors.iceTextSoft,
            ),
          ),
          _divider(),
          Expanded(
            child: _StatCol(
              label: 'Balance',
              cents: net,
              prefix: '',
              showSign: true,
              color: net >= 0 ? AppColors.iceMint : AppColors.iceCoral,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        width: 0.7,
        height: 26,
        color: AppColors.frostMist.withValues(alpha: 0.12),
      );
}

class _StatCol extends StatelessWidget {
  final String label;
  final int cents;
  final String prefix;
  final bool showSign;
  final Color color;

  const _StatCol({
    required this.label,
    required this.cents,
    required this.prefix,
    this.showSign = false,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 10.5,
            color: AppColors.iceTextMuted,
          ),
        ),
        const SizedBox(height: 2),
        MoneyText(
          cents,
          prefix: prefix,
          showSign: showSign,
          compactZeroDecimals: true,
          style: AppTypography.bodyLarge.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
