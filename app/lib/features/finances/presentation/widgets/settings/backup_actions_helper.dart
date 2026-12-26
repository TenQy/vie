import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/features/finances/domain/entities/finances_backup_summary.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';

/// Exports all Finances data as a versioned `.json` file via the native share sheet.
Future<void> exportFinancesBackup(BuildContext context, WidgetRef ref) async {
  try {
    final jsonText =
        await ref.read(financesRepositoryProvider).exportBackupJson();
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final date = '${now.year}-${_p2(now.month)}-${_p2(now.day)}';
    final file = File('${dir.path}/Vie Finanzas $date.json');
    await file.writeAsString(jsonText, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        text: 'Respaldo de Finanzas (Vie)',
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    showIceToast(
      context,
      message: 'No se pudo exportar el respaldo.',
      icon: LucideIcons.triangleAlert,
      accent: AppColors.iceCoral,
    );
  }
}

/// Picks a `.json` backup, validates it, asks confirmation, and restores atomically.
Future<void> importFinancesBackup(BuildContext context, WidgetRef ref) async {
  try {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Seleccionar respaldo de Vie',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final content = utf8.decode(bytes);
    final repo = ref.read(financesRepositoryProvider);
    final summary = repo.parseBackupSummary(content);

    if (!context.mounted) return;
    final confirmed = await showIceConfirmDialog(
      context,
      title: 'Restaurar respaldo',
      message:
          'Se reemplazarán tus datos actuales de Finanzas por:\n${summary.displayCounts}.',
      confirmLabel: 'Restaurar',
      icon: LucideIcons.download,
    );
    if (!confirmed || !context.mounted) return;

    await repo.importBackupJson(content);
    if (!context.mounted) return;
    showIceToast(
      context,
      message: 'Respaldo restaurado (${summary.transactionsCount} mov.)',
      icon: LucideIcons.check,
      accent: AppColors.iceEmerald,
    );
  } on InvalidBackupException catch (error) {
    if (!context.mounted) return;
    showIceToast(
      context,
      message: error.message,
      icon: LucideIcons.triangleAlert,
      accent: AppColors.iceDebtAmber,
    );
  } on FormatException {
    if (!context.mounted) return;
    showIceToast(
      context,
      message: 'El archivo no tiene codificación UTF-8 válida.',
      icon: LucideIcons.triangleAlert,
      accent: AppColors.iceDebtAmber,
    );
  } catch (_) {
    if (!context.mounted) return;
    showIceToast(
      context,
      message: 'No se pudo importar el respaldo.',
      icon: LucideIcons.triangleAlert,
      accent: AppColors.iceCoral,
    );
  }
}

String _p2(int n) => n.toString().padLeft(2, '0');
