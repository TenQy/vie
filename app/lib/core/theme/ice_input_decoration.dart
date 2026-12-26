import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/app_colors.dart';

/// Frosted-ice input styling shared across modal forms.
InputDecoration iceInputDecoration({
  required String label,
  String? hint,
  String? prefix,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(
      color: AppColors.frostMist.withValues(alpha: 0.12),
    ),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefix,
    labelStyle: const TextStyle(
      color: AppColors.iceTextMuted,
      fontSize: 14,
    ),
    floatingLabelStyle: const TextStyle(
      color: AppColors.iceBlue,
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
    ),
    hintStyle: TextStyle(
      color: AppColors.iceTextMuted.withValues(alpha: 0.55),
      fontSize: 14,
    ),
    prefixStyle: const TextStyle(
      color: AppColors.iceTextSoft,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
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
