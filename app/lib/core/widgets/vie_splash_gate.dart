import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/vie_logo_mark.dart';

/// Choreographed crystalline launch splash (~2.35 s + 420 ms exit) triggered
/// after the first painted frame so cold starts never rush the animation.
class VieSplashGate extends StatefulWidget {
  final Widget child;

  const VieSplashGate({super.key, required this.child});

  @override
  State<VieSplashGate> createState() => _VieSplashGateState();
}

class _VieSplashGateState extends State<VieSplashGate>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _exitCtrl;
  late final Animation<double> _rightWing;
  late final Animation<double> _leftWing;
  late final Animation<double> _gem;
  late final Animation<double> _ring;
  late final Animation<double> _sheen;
  late final Animation<double> _wordmark;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _exitScale;
  bool _exiting = false;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2350),
    );
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _rightWing = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.00, 0.38, curve: Curves.easeOutQuart),
    );
    _leftWing = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.12, 0.50, curve: Curves.easeOutQuart),
    );
    _gem = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.42, 0.64, curve: Curves.easeOutCubic),
    );
    _ring = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.42, 0.80, curve: Curves.easeOutCubic),
    );
    _sheen = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.46, 0.82, curve: Curves.easeInOutCubic),
    );
    _wordmark = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.50, 0.76, curve: Curves.easeOutCubic),
    );
    _exitOpacity = CurvedAnimation(
      parent: _exitCtrl,
      curve: Curves.easeInOutCubic,
    );
    _exitScale = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _exitCtrl, curve: Curves.easeOutCubic),
    );

    // Wait for first painted frame + brief settle so cold-start shader compile
    // never eats the opening frames of the animation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_playSequence());
    });
  }

  Future<void> _playSequence() async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    await _introCtrl.forward();
    if (!mounted) return;
    setState(() => _exiting = true);
    await _exitCtrl.forward();
    if (!mounted) return;
    setState(() => _removed = true);
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_removed)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _exiting,
              child: AnimatedBuilder(
                animation: Listenable.merge([_introCtrl, _exitCtrl]),
                builder: (_, _) {
                  final ringScale = 0.62 + (_ring.value * 0.94);
                  final ringOpacity =
                      ((1.0 - _ring.value) * (_ring.value > 0.01 ? 0.42 : 0.0))
                          .clamp(0.0, 0.42);
                  return Opacity(
                    opacity: 1.0 - _exitOpacity.value,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF142540),
                            Color(0xFF0E1B2F),
                            Color(0xFF0A1322),
                          ],
                          stops: [0.0, 0.52, 1.0],
                        ),
                      ),
                      child: Center(
                        child: Transform.scale(
                          scale: _exitScale.value,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 220,
                                height: 220,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Ambient cold caustic halo blooming behind V.
                                    Opacity(
                                      opacity:
                                          (_gem.value * 0.36).clamp(0.0, 0.36),
                                      child: const SizedBox(
                                        width: 220,
                                        height: 220,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              colors: [
                                                Color(0xFF6CA5FA),
                                                Color(0x000E1B2F),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Crisp frost pulse ring as the wings lock.
                                    Opacity(
                                      opacity: ringOpacity,
                                      child: Transform.scale(
                                        scale: ringScale,
                                        child: Container(
                                          width: 150,
                                          height: 150,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.iceLight,
                                              width: 1.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    VieLogoMark(
                                      size: 162,
                                      rightWingProgress: _rightWing.value,
                                      leftWingProgress: _leftWing.value,
                                      gemProgress: _gem.value,
                                      sheenProgress: _sheen.value,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Opacity(
                                opacity: _wordmark.value,
                                child: Transform.translate(
                                  offset:
                                      Offset(0, 12 * (1.0 - _wordmark.value)),
                                  child: Text(
                                    'VIE',
                                    style: AppTypography.titleLarge.copyWith(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w300,
                                      letterSpacing: 11,
                                      color: AppColors.iceTextPrimary,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
