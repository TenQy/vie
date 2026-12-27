import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/vie_logo_mark.dart';

/// Compact branded loading indicator built around [VieLogoMark].
///
/// Distinct from the launch splash: transparent backdrop, looping frost arc,
/// calm breathing scale, and periodic sheen sweep across the logo facets.
class IceLoadingView extends StatefulWidget {
  final String? label;
  final double size;

  const IceLoadingView({
    super.key,
    this.label,
    this.size = 86,
  });

  @override
  State<IceLoadingView> createState() => _IceLoadingViewState();
}

class _IceLoadingViewState extends State<IceLoadingView>
    with TickerProviderStateMixin {
  late final AnimationController _orbitCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _breath;
  late final Animation<double> _sheen;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat(reverse: true);
    _breath = CurvedAnimation(
      parent: _pulseCtrl,
      curve: Curves.easeInOut,
    );
    _sheen = CurvedAnimation(
      parent: _pulseCtrl,
      curve: const Interval(0.15, 0.85, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoSize = widget.size * 0.56;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Subtle breathing cold halo behind the mark.
                RepaintBoundary(
                  child: FadeTransition(
                    opacity: Tween<double>(begin: 0.14, end: 0.30)
                        .animate(_breath),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.iceBlue.withValues(alpha: 0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SizedBox.square(dimension: widget.size * 0.92),
                    ),
                  ),
                ),
                // Thin rotating crystalline arc reading unmistakably as loading.
                RepaintBoundary(
                  child: RotationTransition(
                    turns: _orbitCtrl,
                    child: CustomPaint(
                      size: Size.square(widget.size),
                      painter: const _FrostArcSpinnerPainter(),
                    ),
                  ),
                ),
                // Compact Vie mark breathing gently with a slow facet sheen.
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, _) => Transform.scale(
                    scale: 0.95 + (_breath.value * 0.06),
                    child: VieLogoMark(
                      size: logoSize,
                      sheenProgress: _sheen.value,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.label != null) ...[
            const SizedBox(height: 14),
            FadeTransition(
              opacity: Tween<double>(begin: 0.55, end: 0.90).animate(_breath),
              child: Text(
                widget.label!,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.4,
                  color: AppColors.frostMist,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FrostArcSpinnerPainter extends CustomPainter {
  const _FrostArcSpinnerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 2.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Whisper-subtle circular base track.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.frostMist.withValues(alpha: 0.12),
    );

    // Smooth tapered frost-ice comet arc.
    final arcPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          AppColors.iceBlue.withValues(alpha: 0.0),
          AppColors.iceBlue.withValues(alpha: 0.35),
          AppColors.iceTextPrimary.withValues(alpha: 0.92),
        ],
        stops: const [0.0, 0.58, 1.0],
        endAngle: math.pi * 1.45,
      ).createShader(rect);

    canvas.drawArc(rect, 0.0, math.pi * 1.38, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _FrostArcSpinnerPainter old) => false;
}
