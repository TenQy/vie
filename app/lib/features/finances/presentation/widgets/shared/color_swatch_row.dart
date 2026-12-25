import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../utils/finances_visuals.dart';

/// Single horizontal scrollable row of pastel bank & brand color swatches
/// with edge fades that signal additional colors are available to scroll.
class ColorSwatchRow extends StatefulWidget {
  final String selectedHex;
  final ValueChanged<String> onChanged;

  const ColorSwatchRow({
    super.key,
    required this.selectedHex,
    required this.onChanged,
  });

  @override
  State<ColorSwatchRow> createState() => _ColorSwatchRowState();
}

class _ColorSwatchRowState extends State<ColorSwatchRow> {
  final _scrollCtrl = ScrollController();
  bool _showLeftFade = false;
  bool _showRightFade = true;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_updateFades);
  }

  void _updateFades() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    final left = pos.pixels > 6;
    final right = pos.pixels < pos.maxScrollExtent - 6;
    if (left != _showLeftFade || right != _showRightFade) {
      setState(() {
        _showLeftFade = left;
        _showRightFade = right;
      });
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          colors: [
            _showLeftFade ? Colors.transparent : Colors.white,
            Colors.white,
            Colors.white,
            _showRightFade ? Colors.transparent : Colors.white,
          ],
          stops: const [0.0, 0.08, 0.86, 1.0],
        ).createShader(rect),
        child: ListView.separated(
          controller: _scrollCtrl,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 28, left: 2),
          itemCount: FinancesVisuals.colorPaletteHex.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, index) {
            final hex = FinancesVisuals.colorPaletteHex[index];
            return _SwatchDot(
              hex: hex,
              isSelected: hex.toUpperCase() == widget.selectedHex.toUpperCase(),
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onChanged(hex);
              },
            );
          },
        ),
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  final String hex;
  final bool isSelected;
  final VoidCallback onTap;

  const _SwatchDot({
    required this.hex,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(hex);
    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 30,
          height: 30,
          padding: EdgeInsets.all(isSelected ? 3 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: 0.92)
                  : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.42),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
