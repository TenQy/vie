import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';

/// Shared frosted glass account card container with a softly blended
/// watermark icon and ambient corner glow instead of a boxed icon badge.
class AccountGlassSurface extends StatelessWidget {
  final Color accent;
  final IconData watermarkIcon;
  final EdgeInsets padding;
  final double borderRadius;
  final double gradientStrength;
  final Widget child;

  const AccountGlassSurface({
    super.key,
    required this.accent,
    required this.watermarkIcon,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.gradientStrength = 0.21,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: gradientStrength),
            AppColors.iceGlassMid.withValues(alpha: 0.88),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.25),
          width: 0.85,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Ambient glow + tilted icon dissolving into the background.
            Positioned(
              right: -24,
              top: -28,
              child: IgnorePointer(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withValues(alpha: 0.19),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -10,
              top: -6,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: -0.22,
                  child: Icon(
                    watermarkIcon,
                    size: 74,
                    color: accent.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}
