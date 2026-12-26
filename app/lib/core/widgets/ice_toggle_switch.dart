import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

/// Smooth frosted gradient toggle switch shared across Finances sheets.
class IceToggleSwitch extends StatelessWidget {
  final bool value;
  final double width;
  final double height;
  final double thumbSize;
  final double padding;

  const IceToggleSwitch({
    super.key,
    required this.value,
    this.width = 44,
    this.height = 25,
    this.thumbSize = 19,
    this.padding = 3,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(
                color: AppColors.frostMist.withValues(alpha: 0.14),
                width: 0.7,
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: value ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [AppColors.iceLight, AppColors.iceDeep],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4),
                  width: 0.7,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(padding),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: thumbSize,
                height: thumbSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: value
                          ? AppColors.iceInk.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.18),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
