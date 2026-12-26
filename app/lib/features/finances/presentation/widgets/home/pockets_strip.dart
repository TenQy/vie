import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';

/// Horizontal strip of compact glass pocket tiles with real icon watermarks.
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
        Text(
          'Apartados',
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.iceTextPrimary,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pockets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final pocket = pockets[index];
              final owner = accounts
                  .where((a) => a.id == pocket.accountId)
                  .firstOrNull;
              final parent = owner?.parentAccountId == null
                  ? owner
                  : accounts
                      .where((a) => a.id == owner!.parentAccountId)
                      .firstOrNull;
              return _PocketMiniCard(
                pocket: pocket,
                parentLabel: parent?.name ?? owner?.name ?? '',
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
  final String parentLabel;
  final VoidCallback onTap;

  const _PocketMiniCard({
    required this.pocket,
    required this.parentLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(pocket.colorHex);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 152,
        child: AccountGlassSurface(
          accent: accent,
          watermarkIcon: FinancesVisuals.iconForKey(pocket.iconKey),
          borderRadius: 16,
          gradientStrength: 0.16,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                pocket.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              MoneyText(
                pocket.balanceCents,
                compactZeroDecimals: true,
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.iceTextPrimary,
                ),
              ),
              Text(
                parentLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: accent.withValues(alpha: 0.85),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
