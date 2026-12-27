import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/services/changelog_parser.dart';
import 'package:vie/core/theme/theme.dart';

/// Shared pastel accent color for a changelog category label.
Color changelogCategoryAccent(String title) => switch (title.toLowerCase()) {
      'novedades' => AppColors.iceBlue,
      'mejoras' => AppColors.iceMint,
      'diseño' || 'diseno' => AppColors.iceLavender,
      'correcciones' => AppColors.iceCoral,
      'eliminado' => AppColors.iceDebtAmber,
      'cambios importantes' => AppColors.iceCoral,
      _ => AppColors.frostMist,
    };

/// Shared Lucide icon for a changelog category label.
IconData changelogCategoryIcon(String title) => switch (title.toLowerCase()) {
      'novedades' => LucideIcons.sparkles,
      'mejoras' => LucideIcons.trendingUp,
      'diseño' || 'diseno' => LucideIcons.palette,
      'correcciones' => LucideIcons.wrench,
      'eliminado' => LucideIcons.trash2,
      'cambios importantes' => LucideIcons.triangleAlert,
      _ => LucideIcons.circleDot,
    };

/// Editorial category block shared by `ChangelogScreen` and update sheets.
class ChangelogSectionView extends StatelessWidget {
  final ChangelogSection section;
  final bool compact;

  const ChangelogSectionView({
    super.key,
    required this.section,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = changelogCategoryAccent(section.title);
    final icon = changelogCategoryIcon(section.title);
    final itemFontSize = compact ? 12.6 : 13.5;
    final rowPaddingV = compact ? 10.0 : 13.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Icon(icon, size: compact ? 13.5 : 15, color: accent),
              const SizedBox(width: 7),
              Text(
                section.title,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: compact ? 13.2 : 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.iceTextPrimary,
                  letterSpacing: 0.1,
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 7),
                Text(
                  '${section.items.length}',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.iceTextMuted,
                  ),
                ),
              ],
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 0.7,
                  color: AppColors.frostMist.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 8 : 10),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 15 : 18),
            color: Colors.white.withValues(alpha: 0.032),
            border: Border.all(
              color: AppColors.frostMist.withValues(alpha: 0.075),
              width: 0.75,
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < section.items.length; i++) ...[
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 13 : 15,
                    vertical: rowPaddingV,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: compact ? 6.5 : 7,
                          right: compact ? 9 : 11,
                        ),
                        child: Container(
                          width: 4.5,
                          height: 4.5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          section.items[i],
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: itemFontSize,
                            height: 1.42,
                            color: AppColors.iceTextSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < section.items.length - 1)
                  Container(
                    height: 0.6,
                    margin: EdgeInsets.only(
                      left: compact ? 26 : 30,
                      right: compact ? 13 : 15,
                    ),
                    color: AppColors.frostMist.withValues(alpha: 0.08),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
