import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';

/// Pure aurora-frost crystal surface for large hero summary cards (no corner watermark).
class HeroGlassSurface extends StatelessWidget {
  final Color accent;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const HeroGlassSurface({
    super.key,
    required this.accent,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(18),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(AppColors.iceGlassTop, accent, 0.16)!
                        .withValues(alpha: 0.90),
                    AppColors.iceGlassBottom.withValues(alpha: 0.93),
                  ],
                ),
                border: Border.all(
                  color: AppColors.frostMist.withValues(alpha: 0.15),
                  width: 0.85,
                ),
              ),
            ),
          ),
          // Soft top-center aurora glow giving large cards depth without a corner icon.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: RadialGradient(
                  center: const Alignment(0, -1.15),
                  radius: 1.05,
                  colors: [
                    accent.withValues(alpha: 0.24),
                    AppColors.iceBlue.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Fine top specular frost edge.
          Positioned(
            top: 0,
            left: 28,
            right: 28,
            child: Container(
              height: 0.9,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppColors.frostMist.withValues(alpha: 0.34),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}
