import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import 'money_endpoint.dart';

class EndpointDropdownField extends StatelessWidget {
  final String label;
  final List<MoneyEndpoint> options;
  final MoneyEndpoint? value;
  final ValueChanged<MoneyEndpoint?> onChanged;

  const EndpointDropdownField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selectedValue =
        options.any((e) => e.key == value?.key) ? value : null;

    return DropdownButtonFormField<MoneyEndpoint>(
      initialValue: selectedValue,
      isExpanded: true,
      dropdownColor: AppColors.surfaceElevated,
      decoration: InputDecoration(labelText: label),
      items: options
          .map(
            (e) => DropdownMenuItem<MoneyEndpoint>(
              value: e,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      e.label,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    MoneyFormatter.format(
                      e.balanceCents,
                      compactZeroDecimals: true,
                    ),
                    style: AppTypography.labelSmall.copyWith(
                      color: e.isCredit
                          ? AppColors.warning
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
