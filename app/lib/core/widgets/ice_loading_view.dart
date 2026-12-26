import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

/// Branded frosted-ice loading state featuring a GPU-composited rotating crystal
/// snowflake with zero per-frame Gaussian blur passes.
class IceLoadingView extends StatefulWidget {
  final String? label;

  const IceLoadingView({super.key, this.label = 'Vie'});

  @override
  State<IceLoadingView> createState() => _IceLoadingViewState();
}

class _IceLoadingViewState extends State<IceLoadingView>
    with TickerProviderStateMixin {
  late final AnimationController _spin;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final breathAnim = CurvedAnimation(
      parent: _pulse,
      curve: Curves.easeInOut,
    );
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 112,
            height: 112,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Static radial halo scaled smoothly via GPU transform.
                RepaintBoundary(
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.90, end: 1.14)
                        .animate(breathAnim),
                    child: FadeTransition(
                      opacity: Tween<double>(begin: 0.65, end: 1.0)
                          .animate(breathAnim),
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.iceBlue.withValues(alpha: 0.30),
                              AppColors.iceArcticSteel.withValues(alpha: 0.12),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.50, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Counter-rotating cached frost orbit ring.
                RepaintBoundary(
                  child: RotationTransition(
                    turns: Tween<double>(begin: 1.0, end: 0.0).animate(_spin),
                    child: const CustomPaint(
                      size: Size(92, 92),
                      painter: _FrostOrbitPainter(),
                    ),
                  ),
                ),
                // Cached 6-arm crystal snowflake rotated on the compositor.
                RepaintBoundary(
                  child: RotationTransition(
                    turns: _spin,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.02)
                          .animate(breathAnim),
                      child: const CustomPaint(
                        size: Size(62, 62),
                        painter: _CrystalSnowflakePainter(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.label != null) ...[
            const SizedBox(height: 14),
            FadeTransition(
              opacity: Tween<double>(begin: 0.50, end: 0.85).animate(breathAnim),
              child: Text(
                widget.label!,
                style: AppTypography.displayMedium.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 3.4,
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

class _FrostOrbitPainter extends CustomPainter {
  const _FrostOrbitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = AppColors.frostMist.withValues(alpha: 0.14),
    );

    for (var i = 0; i < 3; i++) {
      final angle = i * math.pi * 2 / 3;
      final pos = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      // Layered translucent halo instead of expensive MaskFilter.blur.
      canvas.drawCircle(
        pos,
        4.2,
        Paint()..color = AppColors.iceBlue.withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        pos,
        1.7,
        Paint()..color = AppColors.iceLight.withValues(alpha: 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FrostOrbitPainter old) => false;
}

class _CrystalSnowflakePainter extends CustomPainter {
  const _CrystalSnowflakePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final armLen = size.width * 0.46;

    final haloPaint = Paint()
      ..color = AppColors.iceBlue.withValues(alpha: 0.22)
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final mainPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.iceTextPrimary,
          AppColors.iceLight,
          AppColors.iceBlue,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: armLen))
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final branchPaint = Paint()
      ..color = AppColors.iceLight.withValues(alpha: 0.85)
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);

      final tip = Offset(0, -armLen);
      canvas.drawLine(Offset.zero, tip, haloPaint);
      canvas.drawLine(Offset.zero, tip, mainPaint);

      _drawPair(canvas, -armLen * 0.46, armLen * 0.20, branchPaint);
      _drawPair(canvas, -armLen * 0.72, armLen * 0.14, branchPaint);

      canvas.drawCircle(
        tip,
        1.5,
        Paint()..color = AppColors.iceTextPrimary.withValues(alpha: 0.92),
      );

      canvas.restore();
    }

    final hex = Path();
    final innerR = armLen * 0.22;
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 - math.pi / 6;
      final pt = Offset(
        center.dx + math.cos(a) * innerR,
        center.dy + math.sin(a) * innerR,
      );
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();
    canvas.drawPath(
      hex,
      Paint()
        ..color = AppColors.iceLight.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      hex,
      Paint()
        ..color = AppColors.iceTextPrimary.withValues(alpha: 0.78)
        ..strokeWidth = 1.15
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawPair(Canvas canvas, double y, double span, Paint paint) {
    final dx = span * 0.82;
    final dy = span * 0.58;
    canvas.drawLine(Offset(0, y), Offset(-dx, y - dy), paint);
    canvas.drawLine(Offset(0, y), Offset(dx, y - dy), paint);
  }

  @override
  bool shouldRepaint(covariant _CrystalSnowflakePainter old) => false;
}
