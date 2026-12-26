import 'dart:ui';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool centerTitle;
  /// Optional tap handler on the title (shows a compact dropdown chevron).
  final VoidCallback? onTitleTap;
  /// When true, renders a frosted obsidian glass backdrop scaled by [scrollProgress].
  final bool glassBackdrop;
  /// Scroll progress in `0.0..1.0` used to smoothly fade in [glassBackdrop].
  final double scrollProgress;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.centerTitle = false,
    this.onTitleTap,
    this.glassBackdrop = false,
    this.scrollProgress = 0.0,
  });

  @override
  Size get preferredSize => Size.fromHeight(subtitle != null ? 68 : 58);

  @override
  Widget build(BuildContext context) {
    final t = glassBackdrop ? scrollProgress.clamp(0.0, 1.0) : 0.0;
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: centerTitle,
      titleSpacing: leading == null ? 20 : 4,
      leading: leading,
      title: _buildTitle(),
      flexibleSpace: glassBackdrop && t > 0.01
          ? SizedBox.expand(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 18 * t,
                    sigmaY: 18 * t,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.iceGlassTop.withValues(alpha: 0.46 * t),
                          AppColors.iceGlassBottom.withValues(alpha: 0.30 * t),
                        ],
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.frostMist.withValues(alpha: 0.13 * t),
                          width: 0.7,
                        ),
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            )
          : null,
      actions: actions == null
          ? null
          : [
              ...actions!,
              const SizedBox(width: 8),
            ],
    );
  }

  Widget _buildTitle() {
    final text = Text(
      title,
      style: AppTypography.displayMedium.copyWith(
        fontSize: onTitleTap == null ? 26 : 23,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: AppColors.textPrimary,
      ),
    );
    final titleWidget = onTitleTap == null
        ? text
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTitleTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: text),
                  const SizedBox(width: 5),
                  const Icon(
                    LucideIcons.chevronDown,
                    size: 18,
                    color: AppColors.iceTextMuted,
                  ),
                ],
              ),
            ),
          );

    if (subtitle == null) {
      return titleWidget;
    }

    return Column(
      crossAxisAlignment:
          centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        titleWidget,
        const SizedBox(height: 2),
        Text(
          subtitle!,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

/// Transparent [Scaffold] that smoothly frosts its [AppHeader] once scrolled.
class IceScrollHeaderScaffold extends StatefulWidget {
  final String title;
  final VoidCallback? onTitleTap;
  final Widget? leading;
  final List<Widget>? actions;
  final Widget body;

  const IceScrollHeaderScaffold({
    super.key,
    required this.title,
    this.onTitleTap,
    this.leading,
    this.actions,
    required this.body,
  });

  @override
  State<IceScrollHeaderScaffold> createState() =>
      _IceScrollHeaderScaffoldState();
}

class _IceScrollHeaderScaffoldState extends State<IceScrollHeaderScaffold> {
  double _scrollProgress = 0.0;

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    // Ignore nested inner tab lists so the outer NestedScrollView offset wins.
    if (notification.depth != 0) return false;
    final next = (notification.metrics.pixels / 44.0).clamp(0.0, 1.0);
    if ((next - _scrollProgress).abs() > 0.02 ||
        (next == 0.0 && _scrollProgress != 0.0) ||
        (next == 1.0 && _scrollProgress != 1.0)) {
      setState(() => _scrollProgress = next);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppHeader(
        title: widget.title,
        onTitleTap: widget.onTitleTap,
        leading: widget.leading,
        actions: widget.actions,
        glassBackdrop: true,
        scrollProgress: _scrollProgress,
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.body,
      ),
    );
  }
}
