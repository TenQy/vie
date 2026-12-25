import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../utils/finances_visuals.dart';

class ColorSwatchRow extends StatelessWidget {
  final String selectedHex;
  final ValueChanged<String> onChanged;

  const ColorSwatchRow({
    super.key,
    required this.selectedHex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final hex in FinancesVisuals.colorPaletteHex)
          _SwatchDot(
            hex: hex,
            isSelected: hex.toUpperCase() == selectedHex.toUpperCase(),
            onTap: () => onChanged(hex),
          ),
      ],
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? AppColors.textPrimary : Colors.transparent,
            width: 2.5,
          ),
        ),
      ),
    );
  }
}
