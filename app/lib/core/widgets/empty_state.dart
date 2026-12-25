import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/theme.dart';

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
                color: const Color(0xFFECF5FC),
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
                    color: const Color(0xFF8CA2BA),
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
    const iceBlue = Color(0xFF9BC7E8);
    const iceText = Color(0xFFDCEDF8);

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
                              iceBlue.withValues(alpha: _pressed ? 0.34 : 0.22),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Icon(
                          widget.icon,
                          size: 16,
                          color: iceText,
                          shadows: [
                            Shadow(
                              color: iceBlue.withValues(alpha: 0.65),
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
                        color: iceText,
                        letterSpacing: 0.15,
                        shadows: [
                          Shadow(
                            color: iceBlue.withValues(
                              alpha: _pressed ? 0.55 : 0.30,
                            ),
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
                        iceBlue.withValues(alpha: _pressed ? 0.85 : 0.52),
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
            const Color(0xFF9BC7E8).withValues(alpha: pressed ? 0.22 : 0.13),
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
            color: const Color(0xFFD6E9F7).withValues(alpha: 0.92),
            shadows: [
              Shadow(
                color: const Color(0xFF9BC7E8).withValues(alpha: 0.45),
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
  static const _iceBlue = Color(0xFF9BC7E8);
  static const _frostMist = Color(0xFFCFE4F5);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // Soft etched glow embedded directly into the background.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _iceBlue.withValues(alpha: 0.18),
            _frostMist.withValues(alpha: 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    // Inner delicate frosted recess (no heavy border).
    canvas.drawCircle(
      center,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..shader = SweepGradient(
          colors: [
            _frostMist.withValues(alpha: 0.24),
            Colors.transparent,
            _iceBlue.withValues(alpha: 0.16),
            Colors.transparent,
            _frostMist.withValues(alpha: 0.24),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.62)),
    );

    // Subtle hexagonal crystal ticks suggesting frost etched around the icon.
    final tickPaint = Paint()
      ..color = _frostMist.withValues(alpha: 0.28)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = (i / 6) * math.pi * 2 - math.pi / 2;
      final start = Offset(center.dx + math.cos(a) * r * 0.72, center.dy + math.sin(a) * r * 0.72);
      final end = Offset(center.dx + math.cos(a) * r * 0.84, center.dy + math.sin(a) * r * 0.84);
      canvas.drawLine(start, end, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
