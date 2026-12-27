import 'dart:async';
import 'dart:ui';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

OverlayEntry? _activeIceToast;
VoidCallback? _activeOnDismissed;

/// Shows a sleek frosted-ice floating toast above the detached bottom nav bar.
void showIceToast(
  BuildContext context, {
  required String message,
  IconData icon = LucideIcons.check,
  Color accent = AppColors.iceMint,
  Duration duration = const Duration(milliseconds: 2200),
  String? actionLabel,
  VoidCallback? onAction,
  VoidCallback? onDismissed,
}) {
  _activeIceToast?.remove();
  _activeIceToast = null;
  _activeOnDismissed?.call();
  _activeOnDismissed = null;

  final overlay = Overlay.maybeOf(context);
  if (overlay == null) {
    onDismissed?.call();
    return;
  }

  _activeOnDismissed = onDismissed;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _IceToastOverlay(
      message: message,
      icon: icon,
      accent: accent,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      onDone: () {
        if (_activeIceToast == entry) {
          _activeIceToast = null;
          final cb = _activeOnDismissed;
          _activeOnDismissed = null;
          cb?.call();
        }
        if (entry.mounted) entry.remove();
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
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDone;

  const _IceToastOverlay({
    required this.message,
    required this.icon,
    required this.accent,
    required this.duration,
    this.actionLabel,
    this.onAction,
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
  Timer? _timer;
  bool _dismissing = false;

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

    unawaited(_ctrl.forward());
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _timer?.cancel();
    await _ctrl.reverse();
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 94;
    final hasAction = widget.actionLabel != null && widget.onAction != null;
    return Positioned(
      left: 20,
      right: 20,
      bottom: bottomInset,
      child: IgnorePointer(
        ignoring: !hasAction,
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
                    padding: EdgeInsets.fromLTRB(
                      14,
                      10,
                      hasAction ? 8 : 16,
                      10,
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
                        if (hasAction) ...[
                          const SizedBox(width: 10),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (_dismissing) return;
                              final action = widget.onAction!;
                              unawaited(_dismiss());
                              action();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: widget.accent.withValues(alpha: 0.20),
                              ),
                              child: Text(
                                widget.actionLabel!,
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.iceTextPrimary,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        ],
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
