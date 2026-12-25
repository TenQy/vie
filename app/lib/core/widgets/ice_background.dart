import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

enum IceIntensity {
  subtle(0.65),
  medium(1.0),
  rich(1.4);

  final double factor;
  const IceIntensity(this.factor);
}

/// Animated pastel ice-blue background combining soft refracted caustics
/// with whisper-subtle translucent crystal facets along the edges.
class IceBackground extends StatefulWidget {
  final Widget child;
  final IceIntensity intensity;

  const IceBackground({
    super.key,
    required this.child,
    this.intensity = IceIntensity.medium,
  });

  @override
  State<IceBackground> createState() => _IceBackgroundState();
}

class _IceBackgroundState extends State<IceBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _facets = <_FacetSpec>[
    _FacetSpec(x: 0.08, y: 0.14, size: 130, sides: 4, angle: -0.42, phase: 0.00, alpha: 0.032),
    _FacetSpec(x: 0.94, y: 0.22, size: 165, sides: 5, angle: 0.34, phase: 0.28, alpha: 0.030),
    _FacetSpec(x: 0.92, y: 0.64, size: 120, sides: 4, angle: -0.78, phase: 0.54, alpha: 0.026),
    _FacetSpec(x: 0.12, y: 0.86, size: 155, sides: 5, angle: 0.22, phase: 0.72, alpha: 0.030),
    _FacetSpec(x: 0.86, y: 0.93, size: 105, sides: 3, angle: -1.10, phase: 0.88, alpha: 0.024),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, _) => CustomPaint(
                painter: _GlacialBackgroundPainter(
                  progress: _controller.value,
                  intensity: widget.intensity.factor,
                  facets: _facets,
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _FacetSpec {
  final double x;
  final double y;
  final double size;
  final int sides;
  final double angle;
  final double phase;
  final double alpha;

  const _FacetSpec({
    required this.x,
    required this.y,
    required this.size,
    required this.sides,
    required this.angle,
    required this.phase,
    required this.alpha,
  });
}

class _GlacialBackgroundPainter extends CustomPainter {
  final double progress;
  final double intensity;
  final List<_FacetSpec> facets;

  static const _glacierBlue = Color(0xFF9BC7E8);
  static const _frostMist = Color(0xFFCFE4F5);
  static const _arcticSteel = Color(0xFF5C8FB5);

  const _GlacialBackgroundPainter({
    required this.progress,
    required this.intensity,
    required this.facets,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintBase(canvas, size);
    _paintCausticPools(canvas, size);
    _paintRefractionWaves(canvas, size);
    for (final facet in facets) {
      _paintSubtleFacet(canvas, size, facet);
    }
  }

  void _paintBase(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF090F1A), Color(0xFF0B1422), Color(0xFF070C15)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _paintCausticPools(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final w = size.width;
    final h = size.height;

    _drawPool(canvas, Offset(w * (0.76 + math.sin(t) * 0.10), h * (0.12 + math.cos(t) * 0.04)), w * 0.85, _glacierBlue, 0.11);
    _drawPool(canvas, Offset(w * (0.18 + math.cos(t) * 0.11), h * (0.44 + math.sin(t) * 0.06)), w * 0.78, _arcticSteel, 0.09);
    _drawPool(canvas, Offset(w * (0.62 - math.sin(t) * 0.12), h * (0.86 - math.cos(t) * 0.05)), w * 0.80, _frostMist, 0.055);
  }

  void _drawPool(Canvas canvas, Offset center, double radius, Color color, double baseAlpha) {
    final a = (baseAlpha * intensity).clamp(0.0, 0.25);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: a), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _paintRefractionWaves(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    _drawWaveBand(canvas, size, size.height * (0.20 + math.sin(t) * 0.03), -size.height * 0.08, 28, t, _frostMist, 0.055, 74);
    _drawWaveBand(canvas, size, size.height * (0.58 + math.cos(t) * 0.04), size.height * 0.06, 22, t + 1.8, _glacierBlue, 0.042, 92);
  }

  void _drawWaveBand(Canvas canvas, Size size, double yBase, double tilt, double amp, double phase, Color color, double baseAlpha, double strokeWidth) {
    final path = Path();
    for (var i = 0; i <= 16; i++) {
      final frac = i / 16;
      final x = -40 + (size.width + 80) * frac;
      final y = yBase + tilt * frac + math.sin(frac * math.pi * 2 + phase) * amp;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    final paint = Paint()
      ..color = color.withValues(alpha: (baseAlpha * intensity).clamp(0.0, 0.14))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);
    canvas.drawPath(path, paint);
  }

  void _paintSubtleFacet(Canvas canvas, Size size, _FacetSpec f) {
    final theta = (progress + f.phase) * math.pi * 2;
    final center = Offset(size.width * f.x + math.sin(theta) * 6, size.height * f.y + math.cos(theta) * 8);
    final angle = f.angle + math.sin(theta) * 0.05;
    final a = (f.alpha * intensity).clamp(0.0, 0.10);
    final pts = <Offset>[
      for (var i = 0; i < f.sides; i++)
        Offset(
          math.cos((i / f.sides) * math.pi * 2) * f.size * (i.isEven ? 1.0 : 0.64),
          math.sin((i / f.sides) * math.pi * 2) * f.size * (i.isEven ? 0.88 : 0.56),
        ),
    ];
    final path = Path()..addPolygon(pts, true);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final bounds = Rect.fromCenter(center: Offset.zero, width: f.size * 2, height: f.size * 2);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_frostMist.withValues(alpha: a * 1.4), _glacierBlue.withValues(alpha: a * 0.5), Colors.transparent],
        ).createShader(bounds),
    );
    canvas.drawLine(pts.first, pts[pts.length ~/ 2], Paint()..color = _frostMist.withValues(alpha: a * 1.1)..strokeWidth = 0.6);
    canvas.drawPath(path, Paint()..color = _frostMist.withValues(alpha: a * 1.7)..strokeWidth = 0.7..style = PaintingStyle.stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlacialBackgroundPainter old) =>
      old.progress != progress || old.intensity != intensity;
}
