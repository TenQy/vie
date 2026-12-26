import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/category_breakdown.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

/// Crystal-lens pastel donut chart with crisp seams, smooth entrance sweep,
/// and interactive center readout.
class CategoryDonutChart extends StatefulWidget {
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
  State<CategoryDonutChart> createState() => _CategoryDonutChartState();
}

class _CategoryDonutChartState extends State<CategoryDonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _sweep;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _sweep = CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
    // Start right after the route transition settles so the sweep is visible.
    Future<void>.delayed(const Duration(milliseconds: 140), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void didUpdateWidget(covariant CategoryDonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.forExpenses != widget.forExpenses ||
        oldWidget.breakdown.totalCents != widget.breakdown.totalCents) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selectedKey == null
        ? null
        : widget.breakdown.entries
            .where((e) => e.key == widget.selectedKey)
            .firstOrNull;
    final centerCents = selected?.totalCents ?? widget.breakdown.totalCents;
    final centerLabel = selected == null
        ? (widget.forExpenses ? 'Gasto total' : 'Ingreso total')
        : '${selected.label} · ${(selected.ratio * 100).round()}%';
    final centerColor = selected == null
        ? AppColors.iceTextPrimary
        : FinancesVisuals.parseColor(selected.colorHex);

    return GestureDetector(
      onTapUp: (details) => _handleTap(details.localPosition),
      child: SizedBox(
        width: 232,
        height: 232,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _sweep,
              builder: (_, _) => CustomPaint(
                size: const Size(232, 232),
                painter: _CrystalDonutPainter(
                  entries: widget.breakdown.entries,
                  selectedKey: widget.selectedKey,
                  sweepProgress: _sweep.value,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 42),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected != null) ...[
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: centerColor.withValues(alpha: 0.16),
                      ),
                      child: Icon(
                        FinancesVisuals.iconForKey(selected.iconKey),
                        size: 16,
                        color: centerColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                  ],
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
                  const SizedBox(height: 2),
                  MoneyText(
                    centerCents,
                    compactZeroDecimals: true,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 23,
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
    if (widget.breakdown.entries.isEmpty) return;
    const center = Offset(116, 116);
    final dx = pos.dx - center.dx;
    final dy = pos.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 62 || dist > 116) {
      widget.onSelect(null);
      return;
    }
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    final targetRatio = angle / (math.pi * 2);

    var acc = 0.0;
    for (final entry in widget.breakdown.entries) {
      acc += entry.ratio;
      if (targetRatio <= acc) {
        widget.onSelect(
          entry.key == widget.selectedKey ? null : entry.key,
        );
        return;
      }
    }
  }
}

class _CrystalDonutPainter extends CustomPainter {
  final List<CategoryBreakdownEntry> entries;
  final String? selectedKey;
  final double sweepProgress;

  const _CrystalDonutPainter({
    required this.entries,
    required this.selectedKey,
    required this.sweepProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.405;

    // Subtle frosted ambient lens behind the chart center.
    canvas.drawCircle(
      center,
      baseRadius - 12,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.iceBlue.withValues(alpha: 0.09),
            AppColors.iceGlassBottom.withValues(alpha: 0.35),
            Colors.transparent,
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: baseRadius)),
    );

    // Outer crystalline hairline track.
    canvas.drawCircle(
      center,
      baseRadius + 16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.frostMist.withValues(alpha: 0.09),
    );

    // Smoked base ring track.
    canvas.drawCircle(
      center,
      baseRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24
        ..color = Colors.white.withValues(alpha: 0.045),
    );

    // Inner beveled glass rim.
    canvas.drawCircle(
      center,
      baseRadius - 16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.frostMist.withValues(alpha: 0.12),
    );

    if (entries.isEmpty || sweepProgress <= 0.001) return;
    final gap = entries.length > 1 ? 0.032 : 0.0;
    var startAngle = -math.pi / 2;

    for (final entry in entries) {
      final rawSweep = entry.ratio * math.pi * 2 * sweepProgress;
      final usableGap = math.min(gap * sweepProgress, rawSweep * 0.35);
      final sweep = math.max(0.0, rawSweep - usableGap);
      if (sweep <= 0.001) {
        startAngle += rawSweep;
        continue;
      }

      final isSelected = selectedKey == entry.key;
      final isDimmed = selectedKey != null && !isSelected;
      final color = FinancesVisuals.parseColor(entry.colorHex);
      final radius = isSelected ? baseRadius + 3 : baseRadius;
      final rect = Rect.fromCircle(center: center, radius: radius);
      final start = startAngle + usableGap / 2;

      // Soft glow behind active slices using butt caps (no seam bulbs).
      if (!isDimmed) {
        canvas.drawArc(
          rect,
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.butt
            ..strokeWidth = isSelected ? 30 : 25
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              isSelected ? 9 : 4,
            )
            ..color = color.withValues(alpha: isSelected ? 0.42 : 0.14),
        );
      }

      // Crisp flat-ended frosted arc for clean parallel gaps.
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.butt
          ..strokeWidth = isSelected ? 28 : 22
          ..color = color.withValues(alpha: isDimmed ? 0.24 : 0.92),
      );

      // Subtle outer specular glass rim along each slice.
      if (!isDimmed && sweep > 0.05) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius + 9),
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.butt
            ..strokeWidth = 1.4
            ..color = Colors.white.withValues(alpha: isSelected ? 0.34 : 0.16),
        );
      }

      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CrystalDonutPainter old) =>
      old.entries != entries ||
      old.selectedKey != selectedKey ||
      old.sweepProgress != sweepProgress;
}
