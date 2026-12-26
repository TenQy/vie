import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

/// Full-width pastel glacier gradient button with subtle haptic press feedback.
class IcePrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const IcePrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  State<IcePrimaryButton> createState() => _IcePrimaryButtonState();
}

class _IcePrimaryButtonState extends State<IcePrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [AppColors.iceLight, AppColors.iceDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.iceBlue.withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.iceInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
