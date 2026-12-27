import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/services/app_update_service.dart';
import 'package:vie/core/services/changelog_parser.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_update_progress_panel.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_ghost_button.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';

/// Prompts the user when a newer GitHub Release APK is available and handles
/// in-app streaming download with a frosted progress bar.
Future<void> showUpdateAvailableSheet(
  BuildContext context, {
  required String currentVersion,
  required AppReleaseInfo release,
  required AppUpdateService updateService,
  bool simulateDownload = false,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _UpdateAvailableSheet(
      currentVersion: currentVersion,
      release: release,
      updateService: updateService,
      simulateDownload: simulateDownload,
    ),
  );
}

enum _DownloadPhase { idle, downloading, readyToInstall, failed }

class _UpdateAvailableSheet extends StatefulWidget {
  final String currentVersion;
  final AppReleaseInfo release;
  final AppUpdateService updateService;
  final bool simulateDownload;

  const _UpdateAvailableSheet({
    required this.currentVersion,
    required this.release,
    required this.updateService,
    required this.simulateDownload,
  });

  @override
  State<_UpdateAvailableSheet> createState() => _UpdateAvailableSheetState();
}

class _UpdateAvailableSheetState extends State<_UpdateAvailableSheet> {
  _DownloadPhase _phase = _DownloadPhase.idle;
  ApkDownloadProgress _progress =
      const ApkDownloadProgress(receivedBytes: 0, totalBytes: 0);
  DownloadCancelToken? _cancelToken;
  String? _downloadedPath;
  String? _statusMessage;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _startDownload() async {
    final apkUrl = widget.release.apkUrl;
    if (apkUrl == null && !widget.simulateDownload) {
      final opened = await widget.updateService.openUrl(widget.release.htmlUrl);
      if (!mounted) return;
      if (!opened) {
        showIceToast(
          context,
          message: 'No se pudo abrir la versión en el navegador.',
          icon: LucideIcons.triangleAlert,
          accent: AppColors.iceCoral,
        );
      } else {
        Navigator.of(context).pop();
      }
      return;
    }

    final token = DownloadCancelToken();
    _cancelToken = token;
    setState(() {
      _phase = _DownloadPhase.downloading;
      _statusMessage = null;
      _progress = const ApkDownloadProgress(receivedBytes: 0, totalBytes: 0);
    });

    if (widget.simulateDownload) {
      await _runSimulatedDownload(token);
      return;
    }

    final result = await widget.updateService.downloadApk(
      url: apkUrl!,
      version: widget.release.version,
      cancelToken: token,
      onProgress: (p) {
        if (!mounted || token.isCancelled) return;
        setState(() => _progress = p);
      },
    );
    if (!mounted || token.isCancelled) return;

    if (result.filePath != null) {
      _downloadedPath = result.filePath;
      setState(() => _phase = _DownloadPhase.readyToInstall);
      await _launchInstaller();
      return;
    }

    final msg = result.failure == ApkDownloadFailure.offline
        ? 'Se perdió la conexión durante la descarga.'
        : 'No se pudo completar la descarga.';
    setState(() {
      _phase = _DownloadPhase.failed;
      _statusMessage = msg;
    });
  }

  Future<void> _runSimulatedDownload(DownloadCancelToken token) async {
    const totalBytes = 32400000;
    const steps = 40;
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 70));
      if (!mounted || token.isCancelled) return;
      final t = Curves.easeInOut.transform(i / steps);
      setState(() {
        _progress = ApkDownloadProgress(
          receivedBytes: (totalBytes * t).round(),
          totalBytes: totalBytes,
        );
      });
    }
    if (!mounted || token.isCancelled) return;
    setState(() {
      _phase = _DownloadPhase.readyToInstall;
      _statusMessage = 'Descarga completa (vista previa)';
    });
  }

  Future<void> _launchInstaller() async {
    if (widget.simulateDownload) {
      showIceToast(
        context,
        message: 'Aquí se abriría el instalador de Android',
        icon: LucideIcons.packageCheck,
        accent: AppColors.iceMint,
      );
      return;
    }
    final path = _downloadedPath;
    if (path == null) return;
    final status = await widget.updateService.installApk(path);
    if (!mounted) return;
    switch (status) {
      case ApkInstallStatus.started:
        Navigator.of(context).pop();
      case ApkInstallStatus.needsPermission:
        setState(() {
          _statusMessage =
              'Activa "Permitir instalar desde Vie" y pulsa Instalar.';
        });
      case ApkInstallStatus.error:
        setState(() {
          _phase = _DownloadPhase.failed;
          _statusMessage = 'No se pudo abrir el instalador.';
        });
    }
  }

  Future<void> _skipVersion() async {
    await widget.updateService.setSkippedVersion(widget.release.version);
    if (!mounted) return;
    Navigator.of(context).pop();
    showIceToast(
      context,
      message: 'Se omitió v${widget.release.version}. Puedes verla en Ajustes.',
      icon: LucideIcons.bellOff,
      accent: AppColors.iceBlue,
    );
  }

  void _cancelDownload() {
    _cancelToken?.cancel();
    _cancelToken = null;
    setState(() {
      _phase = _DownloadPhase.idle;
      _statusMessage = null;
      _progress = const ApkDownloadProgress(receivedBytes: 0, totalBytes: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sections = ChangelogParser.parseSections(widget.release.notes);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UpdateSheetHeader(
          title: 'Nueva versión disponible',
          subtitle: 'v${widget.currentVersion} → v${widget.release.version}',
          subtitleColor: AppColors.iceBlue,
        ),
        if (sections.isNotEmpty || widget.release.notes.isNotEmpty) ...[
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: SingleChildScrollView(
              child: sections.isNotEmpty
                  ? UpdateSectionsColumn(sections: sections)
                  : Text(
                      widget.release.notes,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        height: 1.44,
                        color: AppColors.iceTextSoft,
                      ),
                    ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _buildFooter(),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return switch (_phase) {
      _DownloadPhase.idle => Column(
          key: const ValueKey('upd_idle'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IcePrimaryButton(
              label: (widget.release.apkUrl != null || widget.simulateDownload)
                  ? 'Descargar versión'
                  : 'Ver versión',
              onTap: _startDownload,
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                IceGhostButton(
                  label: 'Más tarde',
                  onTap: () => Navigator.of(context).pop(),
                ),
                IceGhostButton(
                  label: 'Omitir esta versión',
                  onTap: () => unawaited(_skipVersion()),
                ),
              ],
            ),
          ],
        ),
      _DownloadPhase.downloading => UpdateDownloadProgressPanel(
          key: const ValueKey('upd_dl'),
          progress: _progress,
          onCancel: _cancelDownload,
        ),
      _DownloadPhase.readyToInstall => Column(
          key: const ValueKey('upd_ready'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_statusMessage != null) ...[
              Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceMint,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
            ],
            IcePrimaryButton(
              label: 'Instalar ahora',
              onTap: _launchInstaller,
            ),
            const SizedBox(height: 8),
            Center(
              child: IceGhostButton(
                label: 'Más tarde',
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      _DownloadPhase.failed => Column(
          key: const ValueKey('upd_fail'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_statusMessage != null) ...[
              Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceCoral,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
            ],
            IcePrimaryButton(
              label: 'Reintentar descarga',
              onTap: _startDownload,
            ),
            const SizedBox(height: 8),
            Center(
              child: IceGhostButton(
                label: 'Abrir en navegador',
                onTap: () async {
                  final ok = await widget.updateService
                      .openUrl(widget.release.downloadUrl);
                  if (ok && mounted) Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
    };
  }
}
