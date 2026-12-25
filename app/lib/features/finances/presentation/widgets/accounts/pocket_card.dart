import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../utils/finances_visuals.dart';

class PocketCard extends StatelessWidget {
  final PocketEntity pocket;
  final String parentAccountName;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;

  const PocketCard({
    super.key,
    required this.pocket,
    required this.parentAccountName,
    required this.onEdit,
    required this.onAdjust,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(pocket.colorHex);
    final progress = pocket.goalProgress;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                pocket.isCreditBacking
                    ? LucideIcons.shieldCheck
                    : LucideIcons.piggyBank,
                color: color,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pocket.name, style: AppTypography.titleMedium),
                    Text(
                      pocket.isCreditBacking
                          ? '$parentAccountName · Respaldo TDC'
                          : parentAccountName,
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              Text(
                MoneyFormatter.format(pocket.balanceCents),
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  LucideIcons.moreVertical,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                color: AppColors.surfaceElevated,
                onSelected: (v) {
                  if (v == 'adjust') onAdjust();
                  if (v == 'edit') onEdit();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'adjust', child: Text('Ajustar saldo')),
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                ],
              ),
            ],
          ),
          if (progress != null && pocket.goalCents != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Meta: ${MoneyFormatter.format(pocket.goalCents!, compactZeroDecimals: true)}',
              style: AppTypography.labelSmall,
            ),
          ],
        ],
      ),
    );
  }
}
