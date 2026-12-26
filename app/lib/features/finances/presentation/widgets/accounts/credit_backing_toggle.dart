import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/ice_toggle_switch.dart';

/// Frosted toggle card for marking a pocket as credit card debt backing.
class CreditBackingCard extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const CreditBackingCard({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = value ? AppColors.iceBlue : AppColors.iceTextMuted;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: value
                ? [
                    AppColors.iceBlue.withValues(alpha: 0.16),
                    AppColors.iceArcticSteel.withValues(alpha: 0.08),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.04),
                    Colors.white.withValues(alpha: 0.025),
                  ],
          ),
          border: Border.all(
            color: value
                ? AppColors.frostMist.withValues(alpha: 0.30)
                : AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.85,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: value ? 0.28 : 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(
                LucideIcons.shieldCheck,
                size: 18,
                color: value ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Respaldo de crédito',
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: value
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextSoft,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Se compara contra tu deuda TDC',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            IceToggleSwitch(value: value),
          ],
        ),
      ),
    );
  }
}
