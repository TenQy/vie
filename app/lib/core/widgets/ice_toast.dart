import 'dart:ui';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

OverlayEntry? _activeIceToast;

/// Shows a sleek frosted-ice floating toast above the detached bottom nav bar.
void showIceToast(
  BuildContext context, {
  required String message,
  IconData icon = LucideIcons.check,
  Color accent = AppColors.iceMint,
  Duration duration = const Duration(milliseconds: 2200),
}) {
  _activeIceToast?.remove();
  _activeIceToast = null;

  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _IceToastOverlay(
      message: message,
      icon: icon,
      accent: accent,
      duration: duration,
      onDone: () {
        if (_activeIceToast == entry) {
          _activeIceToast = null;
        }
        entry.remove();
      },
    ),
  );
  _activeIceToast = entry;
  overlay.insert(entry);
}

class _IceToastOverlay extends StatefulWidget {
  final String message;
  final IconData icon;
  final Color accent;
  final Duration duration;
  final VoidCallback onDone;

  const _IceToastOverlay({
    required this.message,
    required this.icon,
    required this.accent,
    required this.duration,
    required this.onDone,
  });

  @override
  State<_IceToastOverlay> createState() => _IceToastOverlayState();
}

class _IceToastOverlayState extends State<_IceToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

    _ctrl.forward();
    Future<void>.delayed(widget.duration, () async {
      if (!mounted) return;
      await _ctrl.reverse();
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 94;
    return Positioned(
      left: 20,
      right: 20,
      bottom: bottomInset,
      child: IgnorePointer(
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _fade,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.iceGlassTop.withValues(alpha: 0.90),
                          AppColors.iceGlassBottom.withValues(alpha: 0.92),
                        ],
                      ),
                      border: Border.all(
                        color: widget.accent.withValues(alpha: 0.36),
                        width: 0.85,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.32),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.accent.withValues(alpha: 0.18),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 13,
                            color: widget.accent,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Text(
                            widget.message,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.iceTextPrimary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
