import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/category_breakdown.dart';
import '../../utils/finances_visuals.dart';

/// Pastel ice ring chart drawn with [CustomPainter] — zero external chart deps.
class CategoryDonutChart extends StatelessWidget {
  final CategoryBreakdown breakdown;
  final String? selectedKey;
  final bool forExpenses;
  final ValueChanged<String?> onSelect;

  const CategoryDonutChart({
    super.key,
    required this.breakdown,
    required this.selectedKey,
    required this.forExpenses,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final selected = selectedKey == null
        ? null
        : breakdown.entries.where((e) => e.key == selectedKey).firstOrNull;
    final centerCents = selected?.totalCents ?? breakdown.totalCents;
    final centerLabel = selected == null
        ? (forExpenses ? 'Total gastado' : 'Total ingresado')
        : '${selected.label} · ${(selected.ratio * 100).round()}%';
    final centerColor = selected == null
        ? AppColors.iceTextPrimary
        : FinancesVisuals.parseColor(selected.colorHex);

    return GestureDetector(
      onTapUp: (details) => _handleTap(details.localPosition),
      child: SizedBox(
        width: 210,
        height: 210,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(210, 210),
              painter: _DonutPainter(
                entries: breakdown.entries,
                selectedKey: selectedKey,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 38),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11,
                      color: AppColors.iceTextMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  MoneyText(
                    centerCents,
                    compactZeroDecimals: true,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: centerColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleTap(Offset pos) {
    if (breakdown.entries.isEmpty) return;
    const center = Offset(105, 105);
    final dx = pos.dx - center.dx;
    final dy = pos.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 58 || dist > 105) {
      onSelect(null);
      return;
    }
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    final targetRatio = angle / (math.pi * 2);

    var acc = 0.0;
    for (final entry in breakdown.entries) {
      acc += entry.ratio;
      if (targetRatio <= acc) {
        onSelect(entry.key == selectedKey ? null : entry.key);
        return;
      }
    }
  }
}

class _DonutPainter extends CustomPainter {
  final List<CategoryBreakdownEntry> entries;
  final String? selectedKey;

  const _DonutPainter({
    required this.entries,
    required this.selectedKey,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.41;

    // Subtle frosted base track.
    canvas.drawCircle(
      center,
      baseRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..color = Colors.white.withValues(alpha: 0.05),
    );

    if (entries.isEmpty) return;
    final gap = entries.length > 1 ? 0.045 : 0.0;
    var startAngle = -math.pi / 2;

    for (final entry in entries) {
      final sweep = math.max(0.02, entry.ratio * math.pi * 2 - gap);
      final isSelected = selectedKey == entry.key;
      final isDimmed = selectedKey != null && !isSelected;
      final color = FinancesVisuals.parseColor(entry.colorHex);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isSelected ? 27 : 21
        ..color = color.withValues(alpha: isDimmed ? 0.28 : 0.94);

      final rect = Rect.fromCircle(
        center: center,
        radius: isSelected ? baseRadius + 2 : baseRadius,
      );
      canvas.drawArc(rect, startAngle + gap / 2, sweep, false, paint);
      startAngle += entry.ratio * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.entries != entries || old.selectedKey != selectedKey;
}
