import 'package:material_ui/material_ui.dart';
import 'package:vie/core/services/app_update_service.dart';
import 'package:vie/core/services/changelog_parser.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/changelog_section_view.dart';
import 'package:vie/core/widgets/ice_ghost_button.dart';
import 'package:vie/core/widgets/vie_logo_mark.dart';

/// Frosted progress bar with moving shimmer shown while streaming an APK.
class UpdateDownloadProgressPanel extends StatefulWidget {
  final ApkDownloadProgress progress;
  final VoidCallback onCancel;

  const UpdateDownloadProgressPanel({
    super.key,
    required this.progress,
    required this.onCancel,
  });

  @override
  State<UpdateDownloadProgressPanel> createState() =>
      _UpdateDownloadProgressPanelState();
}

class _UpdateDownloadProgressPanelState
    extends State<UpdateDownloadProgressPanel>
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

/// Compact logo + title/subtitle header for update sheets.
class UpdateSheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color subtitleColor;

  const UpdateSheetHeader({
    super.key,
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

/// Renders compact changelog sections separated by subtle spacing.
class UpdateSectionsColumn extends StatelessWidget {
  final List<ChangelogSection> sections;

  const UpdateSectionsColumn({super.key, required this.sections});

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
