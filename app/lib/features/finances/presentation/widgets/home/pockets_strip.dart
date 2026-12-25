import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../utils/finances_visuals.dart';

class PocketsStrip extends StatelessWidget {
  final List<PocketEntity> pockets;
  final List<AccountEntity> accounts;
  final ValueChanged<PocketEntity> onTapPocket;

  const PocketsStrip({
    super.key,
    required this.pockets,
    required this.accounts,
    required this.onTapPocket,
  });

  @override
  Widget build(BuildContext context) {
    if (pockets.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Apartados', style: AppTypography.titleMedium),
        const SizedBox(height: 10),
        SizedBox(
          height: 88,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pockets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final pocket = pockets[index];
              final parent = accounts
                  .where((a) => a.id == pocket.accountId)
                  .firstOrNull;
              return _PocketMiniCard(
                pocket: pocket,
                parentName: parent?.name ?? '',
                onTap: () => onTapPocket(pocket),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PocketMiniCard extends StatelessWidget {
  final PocketEntity pocket;
  final String parentName;
  final VoidCallback onTap;

  const _PocketMiniCard({
    required this.pocket,
    required this.parentName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(pocket.colorHex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 152,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    pocket.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              MoneyFormatter.format(
                pocket.balanceCents,
                compactZeroDecimals: true,
              ),
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              parentName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
