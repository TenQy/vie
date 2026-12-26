import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/app_colors.dart';

/// Shows a frosted-ice bottom sheet with keyboard padding outside the blur layer
/// so IME animations stay fluid.
Future<T?> showIceBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool includeHandle = true,
  EdgeInsets contentPadding = const EdgeInsets.fromLTRB(20, 10, 20, 24),
  Duration duration = const Duration(milliseconds: 300),
  Duration reverseDuration = const Duration(milliseconds: 220),
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AnimationStyle(
      duration: duration,
      reverseDuration: reverseDuration,
      curve: Curves.easeOutCubic,
    ),
    builder: (ctx) => IceBottomSheetShell(
      includeHandle: includeHandle,
      contentPadding: contentPadding,
      child: builder(ctx),
    ),
  );
}

class IceBottomSheetShell extends StatelessWidget {
  final Widget child;
  final bool includeHandle;
  final EdgeInsets contentPadding;

  const IceBottomSheetShell({
    super.key,
    required this.child,
    this.includeHandle = true,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 10, 20, 24),
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: contentPadding,
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.iceGlassTop.withValues(alpha: 0.92),
                    AppColors.iceGlassBottom.withValues(alpha: 0.96),
                  ],
                ),
                border: Border(
                  top: BorderSide(
                    color: AppColors.frostMist.withValues(alpha: 0.2),
                    width: 0.9,
                  ),
                ),
              ),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (includeHandle)
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: AppColors.frostMist.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
