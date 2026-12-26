import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_ghost_button.dart';

export 'package:vie/core/widgets/ice_ghost_button.dart';

/// Minimal empty state with an etched frosted-ice icon and optional ghost CTA.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final double iconSize;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.iconSize = 36,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAction = action ??
        (actionLabel != null && onAction != null
            ? IceGhostButton(
                label: actionLabel!,
                icon: actionIcon,
                onTap: onAction!,
              )
            : null);

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 20, 36, 64),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _FrostedEtchedIcon(icon: icon, size: iconSize),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.displayMedium.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.iceTextPrimary,
              ),
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 270),
                child: Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.iceTextMuted,
                  ),
                ),
              ),
            ],
            if (resolvedAction != null) ...[
              const SizedBox(height: 26),
              resolvedAction,
            ],
          ],
        ),
      ),
    );
  }
}

class _FrostedEtchedIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const _FrostedEtchedIcon({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      height: 112,
      child: CustomPaint(
        painter: _FrostHaloPainter(),
        child: Center(
          child: Icon(
            icon,
            size: size,
            color: AppColors.iceTextSoft.withValues(alpha: 0.92),
            shadows: [
              Shadow(
                color: AppColors.iceBlue.withValues(alpha: 0.45),
                blurRadius: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrostHaloPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.iceBlue.withValues(alpha: 0.18),
            AppColors.frostMist.withValues(alpha: 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    canvas.drawCircle(
      center,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..shader = SweepGradient(
          colors: [
            AppColors.frostMist.withValues(alpha: 0.24),
            Colors.transparent,
            AppColors.iceBlue.withValues(alpha: 0.16),
            Colors.transparent,
            AppColors.frostMist.withValues(alpha: 0.24),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.62)),
    );

    final tickPaint = Paint()
      ..color = AppColors.frostMist.withValues(alpha: 0.28)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = (i / 6) * math.pi * 2 - math.pi / 2;
      final start = Offset(
        center.dx + math.cos(a) * r * 0.72,
        center.dy + math.sin(a) * r * 0.72,
      );
      final end = Offset(
        center.dx + math.cos(a) * r * 0.84,
        center.dy + math.sin(a) * r * 0.84,
      );
      canvas.drawLine(start, end, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
