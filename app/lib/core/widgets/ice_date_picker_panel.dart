import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/theme.dart';
import '../utils/date_helpers.dart';

/// In-sheet frosted date picker with quick shortcuts and a compact monthly grid.
class IceDatePickerPanel extends StatefulWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback onBack;

  const IceDatePickerPanel({
    super.key,
    required this.selectedDate,
    required this.onSelect,
    required this.onBack,
  });

  @override
  State<IceDatePickerPanel> createState() => _IceDatePickerPanelState();
}

class _IceDatePickerPanelState extends State<IceDatePickerPanel> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth =
        DateTime(widget.selectedDate.year, widget.selectedDate.month);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dayBefore = today.subtract(const Duration(days: 2));
    final selected = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                widget.onBack();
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
            Text(
              'Elegir fecha',
              style: AppTypography.titleLarge.copyWith(fontSize: 20),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickDayChip(
                label: 'Hoy',
                isSelected: selected == today,
                onTap: () => _pick(today),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickDayChip(
                label: 'Ayer',
                isSelected: selected == yesterday,
                onTap: () => _pick(yesterday),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickDayChip(
                label: 'Antier',
                isSelected: selected == dayBefore,
                onTap: () => _pick(dayBefore),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Colors.white.withValues(alpha: 0.03),
            border: Border.all(
              color: AppColors.frostMist.withValues(alpha: 0.09),
              width: 0.8,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _MonthArrow(
                    icon: LucideIcons.chevronLeft,
                    onTap: () => _shiftMonth(-1),
                  ),
                  Expanded(
                    child: Text(
                      DateHelpers.formatMonthYear(_visibleMonth),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.iceTextPrimary,
                      ),
                    ),
                  ),
                  _MonthArrow(
                    icon: LucideIcons.chevronRight,
                    onTap: () => _shiftMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final day in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                    Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 11,
                            color: AppColors.iceTextMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              ..._buildWeeks(today, selected),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildWeeks(DateTime today, DateTime selected) {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final rows = <Widget>[];

    for (var start = 0; start < totalCells; start += 7) {
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _buildDayCell(
                    dayNumber: start + i - leadingBlanks + 1,
                    daysInMonth: daysInMonth,
                    today: today,
                    selected: selected,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  Widget _buildDayCell({
    required int dayNumber,
    required int daysInMonth,
    required DateTime today,
    required DateTime selected,
  }) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 36);
    }
    final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNumber);
    final isSelected = date == selected;
    final isToday = date == today;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _pick(date),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected
                ? AppColors.iceBlue
                : (isToday
                    ? AppColors.iceBlue.withValues(alpha: 0.14)
                    : Colors.transparent),
            border: isToday && !isSelected
                ? Border.all(
                    color: AppColors.iceBlue.withValues(alpha: 0.45),
                    width: 0.9,
                  )
                : null,
          ),
          child: Text(
            '$dayNumber',
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 13,
              fontWeight:
                  isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? AppColors.iceInk
                  : AppColors.iceTextSoft,
            ),
          ),
        ),
      ),
    );
  }

  void _shiftMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _pick(DateTime day) {
    HapticFeedback.selectionClick();
    widget.onSelect(
      DateTime(
        day.year,
        day.month,
        day.day,
        widget.selectedDate.hour,
        widget.selectedDate.minute,
      ),
    );
  }
}

class _QuickDayChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickDayChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? AppColors.iceBlue.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: isSelected
                ? AppColors.frostMist.withValues(alpha: 0.45)
                : AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color:
                isSelected ? AppColors.iceTextPrimary : AppColors.iceTextSoft,
          ),
        ),
      ),
    );
  }
}

class _MonthArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MonthArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18, color: AppColors.iceTextSoft),
      ),
    );
  }
}
