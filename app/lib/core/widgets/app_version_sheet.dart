import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/services/app_update_service.dart';
import 'package:vie/core/services/changelog_parser.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/changelog_section_view.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_ghost_button.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/vie_logo_mark.dart';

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

/// Celebratory sheet shown once after updating to a newer version.
Future<void> showWhatsNewSheet(
  BuildContext context, {
  required ChangelogRelease release,
  VoidCallback? onViewAll,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _UpdateSheetHeader(
          title: 'Vie se actualizó',
          subtitle: release.date.isEmpty
              ? 'Versión ${release.version}'
              : 'Versión ${release.version} · ${release.date}',
          subtitleColor: AppColors.iceMint,
        ),
        if (release.sections.isNotEmpty) ...[
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              child: _SectionsColumn(sections: release.sections),
            ),
          ),
        ],
        const SizedBox(height: 20),
        IcePrimaryButton(
          label: 'Continuar',
          onTap: () => Navigator.of(sheetContext).pop(),
        ),
        if (onViewAll != null) ...[
          const SizedBox(height: 8),
          Center(
            child: IceGhostButton(
              label: 'Ver todo el historial',
              onTap: () {
                Navigator.of(sheetContext).pop();
                onViewAll();
              },
            ),
          ),
        ],
      ],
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
        _UpdateSheetHeader(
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
                  ? _SectionsColumn(sections: sections)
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
            Center(
              child: IceGhostButton(
                label: 'Más tarde',
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      _DownloadPhase.downloading => _DownloadProgressPanel(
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

class _DownloadProgressPanel extends StatefulWidget {
  final ApkDownloadProgress progress;
  final VoidCallback onCancel;

  const _DownloadProgressPanel({
    super.key,
    required this.progress,
    required this.onCancel,
  });

  @override
  State<_DownloadProgressPanel> createState() => _DownloadProgressPanelState();
}

class _DownloadProgressPanelState extends State<_DownloadProgressPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fraction = widget.progress.fraction;
    final pctText = fraction != null ? '${(fraction * 100).round()}%' : '';
    final sizeText = widget.progress.totalBytes > 0
        ? '${formatMegabytes(widget.progress.receivedBytes)} / ${formatMegabytes(widget.progress.totalBytes)}'
        : formatMegabytes(widget.progress.receivedBytes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              pctText.isEmpty ? 'Descargando...' : 'Descargando · $pctText',
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.iceTextPrimary,
              ),
            ),
            const Spacer(),
            Text(
              sizeText,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11.5,
                color: AppColors.iceTextMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: Colors.white.withValues(alpha: 0.08)),
                LayoutBuilder(
                  builder: (_, constraints) {
                    final targetWidth = fraction != null
                        ? constraints.maxWidth * fraction
                        : constraints.maxWidth * 0.35;
                    return AnimatedBuilder(
                      animation: _shimmerCtrl,
                      builder: (_, _) {
                        final left = fraction != null
                            ? 0.0
                            : (constraints.maxWidth - targetWidth) *
                                _shimmerCtrl.value;
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Transform.translate(
                            offset: Offset(left, 0),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              width: targetWidth,
                              height: 10,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.iceBlue,
                                    AppColors.iceLight,
                                    AppColors.iceBlue,
                                  ],
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: FractionallySizedBox(
                                  widthFactor: 0.45,
                                  heightFactor: 1.0,
                                  alignment: Alignment(
                                    -1.8 + (_shimmerCtrl.value * 3.6),
                                    0,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.white.withValues(alpha: 0.0),
                                          Colors.white.withValues(alpha: 0.45),
                                          Colors.white.withValues(alpha: 0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: IceGhostButton(
            label: 'Cancelar',
            onTap: widget.onCancel,
          ),
        ),
      ],
    );
  }
}

class _UpdateSheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color subtitleColor;

  const _UpdateSheetHeader({
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const VieLogoMark(size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleLarge.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.labelSmall.copyWith(
                  color: subtitleColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionsColumn extends StatelessWidget {
  final List<ChangelogSection> sections;

  const _SectionsColumn({required this.sections});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          ChangelogSectionView(section: sections[i], compact: true),
          if (i < sections.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }
}
