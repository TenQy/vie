import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

/// Borderless etched-frost action button blending a soft halo with minimal text.
class IceGhostButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  const IceGhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  @override
  State<IceGhostButton> createState() => _IceGhostButtonState();
}

class _IceGhostButtonState extends State<IceGhostButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: CustomPaint(
          painter: _FrostButtonGlowPainter(pressed: _pressed),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.iceBlue
                                  .withValues(alpha: _pressed ? 0.34 : 0.22),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Icon(
                          widget.icon,
                          size: 16,
                          color: AppColors.iceTextSoft,
                          shadows: [
                            Shadow(
                              color: AppColors.iceBlue.withValues(alpha: 0.65),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.label,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.iceTextSoft,
                        letterSpacing: 0.15,
                        shadows: [
                          Shadow(
                            color: AppColors.iceBlue
                                .withValues(alpha: _pressed ? 0.55 : 0.30),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 1.0,
                  width: _pressed ? 116 : 84,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.iceBlue
                            .withValues(alpha: _pressed ? 0.85 : 0.52),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostButtonGlowPainter extends CustomPainter {
  final bool pressed;

  const _FrostButtonGlowPainter({required this.pressed});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.56;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, 0.52);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.iceBlue.withValues(alpha: pressed ? 0.22 : 0.13),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FrostButtonGlowPainter old) =>
      old.pressed != pressed;
}
