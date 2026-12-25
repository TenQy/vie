import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// Frosted-ice input styling shared across modal forms.
InputDecoration iceInputDecoration({
  required String label,
  String? hint,
  String? prefix,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(
      color: AppColors.frostMist.withValues(alpha: 0.10),
    ),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefix,
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.045),
    enabledBorder: border,
    border: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.iceBlue, width: 1.1),
    ),
  );
}
