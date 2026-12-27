import 'dart:async';
import 'package:material_ui/material_ui.dart';

/// Vector brand mark for Vie ("V" superpuesta en cristal con gema champán).
///
/// Renders via anti-aliased GPU [CustomPainter] so the mark stays razor-sharp
/// at any scale (nav icons, headers, splash screen) and supports smooth color
/// cross-fades via [colorMix] (`0.0` monochrome .. `1.0` full crystal color).
class VieLogoMark extends StatelessWidget {
  final double size;
  final double rightWingProgress;
  final double leftWingProgress;
  final double gemProgress;
  final double sheenProgress;
  final bool monochrome;
  final double? colorMix;
  final Color monochromeColor;

  const VieLogoMark({
    super.key,
    required this.size,
    this.rightWingProgress = 1.0,
    this.leftWingProgress = 1.0,
    this.gemProgress = 1.0,
    this.sheenProgress = 0.0,
    this.monochrome = false,
    this.colorMix,
    this.monochromeColor = const Color(0xFF8CA2BA),
  });

  @override
  Widget build(BuildContext context) {
    final resolvedMix = (colorMix ?? (monochrome ? 0.0 : 1.0)).clamp(0.0, 1.0);
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _VieLogoPainter(
            rightWingProgress: rightWingProgress.clamp(0.0, 1.0),
            leftWingProgress: leftWingProgress.clamp(0.0, 1.0),
            gemProgress: gemProgress.clamp(0.0, 1.0),
            sheenProgress: sheenProgress.clamp(0.0, 1.0),
            colorMix: resolvedMix,
            monochromeColor: monochromeColor,
            drawSoftShadow: size >= 40,
          ),
        ),
      ),
    );
  }
}

class _VieLogoPainter extends CustomPainter {
  final double rightWingProgress;
  final double leftWingProgress;
  final double gemProgress;
  final double sheenProgress;
  final double colorMix;
  final Color monochromeColor;
  final bool drawSoftShadow;

  const _VieLogoPainter({
    required this.rightWingProgress,
    required this.leftWingProgress,
    required this.gemProgress,
    required this.sheenProgress,
    required this.colorMix,
    required this.monochromeColor,
    required this.drawSoftShadow,
  });

  static const _baseSize = 1024.0;
  static const _apex = Offset(512, 822);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _baseSize;
    canvas.save();
    canvas.scale(scale, scale);

    _drawRightWing(canvas);
    _drawLeftWing(canvas);
    if (colorMix > 0.02 && gemProgress > 0.01) {
      _drawGem(canvas);
    }
    if (colorMix > 0.02 && sheenProgress > 0.01 && sheenProgress < 0.99) {
      _drawSheen(canvas);
    }

    canvas.restore();
  }

  Color _blend(Color target, double alpha, {double monoAlpha = 1.0}) {
    final mono = monochromeColor.withValues(alpha: monoAlpha * alpha);
    final col = target.withValues(alpha: alpha);
    return Color.lerp(mono, col, colorMix)!;
  }

  void _drawRightWing(Canvas canvas) {
    if (rightWingProgress <= 0.001) return;
    final t = rightWingProgress;
    final inv = 1.0 - t;
    canvas.save();
    canvas.translate(180 * inv, -120 * inv);
    canvas.translate(_apex.dx, _apex.dy);
    canvas.rotate(-0.20 * inv);
    canvas.translate(-_apex.dx, -_apex.dy);

    final outer = _poly(const [
      Offset(512, 822),
      Offset(738, 214),
      Offset(826, 288),
      Offset(552, 822),
    ]);
    final inner = _poly(const [
      Offset(512, 822),
      Offset(738, 214),
      Offset(656, 262),
      Offset(464, 716),
    ]);

    final outerPaint = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _blend(const Color(0xFF1B3A90), t, monoAlpha: 0.56),
          _blend(const Color(0xFF2E5BC0), t, monoAlpha: 0.58),
          _blend(const Color(0xFF6F9CD8), t, monoAlpha: 0.62),
          _blend(const Color(0xFFC8E1F6), t, monoAlpha: 0.65),
        ],
        stops: const [0.0, 0.38, 0.66, 1.0],
      ).createShader(const Rect.fromLTRB(512, 215, 814, 818));
    final innerPaint = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _blend(const Color(0xFF2E59C0), t, monoAlpha: 0.62),
          _blend(const Color(0xFF4A7CE0), t, monoAlpha: 0.64),
          _blend(const Color(0xFFA6CBF4), t, monoAlpha: 0.68),
          _blend(const Color(0xFFE8F4FE), t, monoAlpha: 0.72),
        ],
        stops: const [0.0, 0.36, 0.64, 1.0],
      ).createShader(const Rect.fromLTRB(464, 215, 738, 818));
    canvas.drawPath(outer, outerPaint);
    canvas.drawPath(inner, innerPaint);

    if (colorMix > 0.05) {
      canvas.drawLine(
        const Offset(738, 214),
        _apex,
        Paint()
          ..isAntiAlias = true
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.24 * t * colorMix)
          ..strokeWidth = 2.4,
      );
    }
    canvas.restore();
  }

  void _drawLeftWing(Canvas canvas) {
    if (leftWingProgress <= 0.001) return;
    final t = leftWingProgress;
    final inv = 1.0 - t;
    canvas.save();
    canvas.translate(-180 * inv, -120 * inv);
    canvas.translate(_apex.dx, _apex.dy);
    canvas.rotate(0.20 * inv);
    canvas.translate(-_apex.dx, -_apex.dy);

    final outer = _poly(const [
      Offset(512, 822),
      Offset(286, 214),
      Offset(198, 288),
      Offset(472, 822),
    ]);
    final inner = _poly(const [
      Offset(512, 822),
      Offset(286, 214),
      Offset(368, 262),
      Offset(560, 716),
    ]);

    if (drawSoftShadow && colorMix > 0.1) {
      canvas.save();
      canvas.translate(10, 8);
      final shadowPaint = Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFF040A18).withValues(alpha: 0.55 * t * colorMix)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawPath(outer, shadowPaint);
      canvas.drawPath(inner, shadowPaint);
      canvas.restore();
    }

    final outerPaint = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _blend(const Color(0xFF3C70DB), t, monoAlpha: 0.88),
          _blend(const Color(0xFF6094EE), t, monoAlpha: 0.92),
          _blend(const Color(0xFFB0D3F7), t, monoAlpha: 0.96),
          _blend(const Color(0xFFECF6FC), t),
        ],
        stops: const [0.0, 0.34, 0.60, 1.0],
      ).createShader(const Rect.fromLTRB(198, 215, 512, 818));
    final innerPaint = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _blend(const Color(0xFF5B92FA), t, monoAlpha: 0.94),
          _blend(const Color(0xFF89BBFD), t, monoAlpha: 0.96),
          _blend(const Color(0xFFE6F3FE), t),
          _blend(const Color(0xFFFFFFFF), t),
        ],
        stops: const [0.0, 0.30, 0.56, 1.0],
      ).createShader(const Rect.fromLTRB(286, 215, 560, 818));
    canvas.drawPath(outer, outerPaint);
    canvas.drawPath(inner, innerPaint);

    if (colorMix > 0.05) {
      canvas.drawLine(
        const Offset(286, 214),
        _apex,
        Paint()
          ..isAntiAlias = true
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.36 * t * colorMix)
          ..strokeWidth = 2.6,
      );
    }
    canvas.restore();
  }

  void _drawGem(Canvas canvas) {
    const center = Offset(512, 682);
    final s = Curves.easeOutBack.transform(gemProgress);
    final opacity = (gemProgress * colorMix).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(s, s);
    canvas.translate(-center.dx, -center.dy);

    canvas.drawPath(
      _poly(const [
        Offset(512, 732),
        Offset(488, 676),
        Offset(512, 644),
        Offset(536, 676),
      ]),
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFF0D1A2E).withValues(alpha: opacity),
    );
    canvas.drawPath(
      _poly(const [
        Offset(512, 720),
        Offset(494, 676),
        Offset(512, 654),
        Offset(530, 676),
      ]),
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFFF8E7B2).withValues(alpha: opacity),
    );
    canvas.drawPath(
      _poly(const [
        Offset(512, 720),
        Offset(530, 676),
        Offset(512, 654),
      ]),
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFFE6C97E).withValues(alpha: opacity),
    );
    canvas.drawPath(
      _poly(const [
        Offset(512, 654),
        Offset(494, 676),
        Offset(512, 680),
      ]),
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFFFFF8E2).withValues(alpha: opacity),
    );
    canvas.restore();
  }

  void _drawSheen(Canvas canvas) {
    final fullV = Path()
      ..addPath(
        _poly(const [
          Offset(512, 822),
          Offset(738, 214),
          Offset(826, 288),
          Offset(552, 822),
        ]),
        Offset.zero,
      )
      ..addPath(
        _poly(const [
          Offset(512, 822),
          Offset(738, 214),
          Offset(656, 262),
          Offset(464, 716),
        ]),
        Offset.zero,
      )
      ..addPath(
        _poly(const [
          Offset(512, 822),
          Offset(286, 214),
          Offset(198, 288),
          Offset(472, 822),
        ]),
        Offset.zero,
      )
      ..addPath(
        _poly(const [
          Offset(512, 822),
          Offset(286, 214),
          Offset(368, 262),
          Offset(560, 716),
        ]),
        Offset.zero,
      );

    final yCenter = 920.0 - (sheenProgress * 860.0);
    final band = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.42 * colorMix),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.34, 0.50, 0.66],
      ).createShader(Rect.fromLTWH(160, yCenter - 170, 704, 340));

    canvas.save();
    canvas.clipPath(fullV);
    canvas.drawRect(const Rect.fromLTWH(160, 180, 704, 680), band);
    canvas.restore();
  }

  Path _poly(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _VieLogoPainter old) =>
      old.rightWingProgress != rightWingProgress ||
      old.leftWingProgress != leftWingProgress ||
      old.gemProgress != gemProgress ||
      old.sheenProgress != sheenProgress ||
      old.colorMix != colorMix ||
      old.monochromeColor != monochromeColor ||
      old.drawSoftShadow != drawSoftShadow;
}

/// Bottom-nav brand mark that smoothly illuminates from monochrome frost into
/// full crystal color (with a subtle icy sheen) and smoothly dissolves back
/// out when leaving the tab.
class VieNavLogoIcon extends StatefulWidget {
  final bool selected;
  final double size;
  final Color inactiveColor;

  const VieNavLogoIcon({
    super.key,
    required this.selected,
    this.size = 23,
    this.inactiveColor = const Color(0xFF8CA2BA),
  });

  @override
  State<VieNavLogoIcon> createState() => _VieNavLogoIconState();
}

class _VieNavLogoIconState extends State<VieNavLogoIcon>
    with TickerProviderStateMixin {
  late final AnimationController _activeCtrl;
  late final AnimationController _sheenCtrl;
  late final Animation<double> _colorOpacity;

  @override
  void initState() {
    super.initState();
    _activeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 340),
      value: widget.selected ? 1.0 : 0.0,
    );
    _sheenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _colorOpacity = CurvedAnimation(
      parent: _activeCtrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant VieNavLogoIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) {
      if (widget.selected) {
        unawaited(_activeCtrl.forward());
        unawaited(_sheenCtrl.forward(from: 0.0));
      } else {
        unawaited(_activeCtrl.reverse());
        unawaited(_sheenCtrl.reverse(from: 1.0));
      }
    }
  }

  @override
  void dispose() {
    _activeCtrl.dispose();
    _sheenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Keep the monochrome base fully opaque so leaving never dips alpha.
          VieLogoMark(
            size: widget.size,
            monochrome: true,
            monochromeColor: widget.inactiveColor,
          ),
          AnimatedBuilder(
            animation: Listenable.merge([_activeCtrl, _sheenCtrl]),
            builder: (_, _) => Opacity(
              opacity: _colorOpacity.value,
              child: VieLogoMark(
                size: widget.size,
                sheenProgress: _sheenCtrl.value,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
