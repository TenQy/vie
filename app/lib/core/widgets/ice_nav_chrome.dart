import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/app_colors.dart';

/// Paints a diagonal refractive border — brighter frost on opposing corners.
class CrystalRimPainter extends CustomPainter {
  final double radius;

  const CrystalRimPainter({required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.frostMist.withValues(alpha: 0.34),
          AppColors.iceBlue.withValues(alpha: 0.06),
          AppColors.frostMist.withValues(alpha: 0.22),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant CrystalRimPainter old) => old.radius != radius;
}

/// Detached circular frosted-ice action button used beside the floating nav pill.
class IceActionButton extends StatefulWidget {
  final double size;
  final String tooltip;
  final VoidCallback onTap;

  const IceActionButton({
    super.key,
    required this.size,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<IceActionButton> createState() => _IceActionButtonState();
}

class _IceActionButtonState extends State<IceActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.91 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.iceLight, AppColors.iceDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 0.9,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.iceBlue.withValues(alpha: 0.30),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              LucideIcons.plus,
              color: AppColors.iceInk,
              size: 25,
            ),
          ),
        ),
      ),
    );
  }
}
