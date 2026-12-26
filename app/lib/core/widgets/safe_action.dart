import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_toast.dart';

/// Runs an async persistence action and shows a frosted error toast on failure.
/// Returns `true` when [action] completed successfully.
Future<bool> runSafeAction(
  BuildContext context,
  Future<void> Function() action, {
  String fallbackMessage = 'No se pudo guardar el cambio. Intenta de nuevo.',
}) async {
  try {
    await action();
    return true;
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint('runSafeAction failed: $error\n$stackTrace');
    }
    if (context.mounted) {
      showIceToast(
        context,
        message: fallbackMessage,
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
    }
    return false;
  }
}
