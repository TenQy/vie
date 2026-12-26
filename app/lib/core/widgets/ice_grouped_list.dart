import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

/// Shared frosted glass group container with subtle inset dividers between rows.
class IceGroupedList extends StatelessWidget {
  final List<Widget> children;
  final double dividerIndent;
  final bool dimmed;

  const IceGroupedList({
    super.key,
    required this.children,
    this.dividerIndent = 60,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: dimmed ? 0.56 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  indent: dividerIndent,
                  endIndent: 14,
                  color: AppColors.frostMist.withValues(alpha: 0.08),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Quiet section label used above grouped lists and settings blocks.
class IceSectionLabel extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const IceSectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(left: 4),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.iceTextMuted,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
