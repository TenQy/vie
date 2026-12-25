import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/account_entity.dart';
import '../../utils/finances_visuals.dart';

class AccountCard extends StatelessWidget {
  final AccountEntity account;
  final int pocketsTotalCents;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;
  final VoidCallback? onAddCreditCard;

  const AccountCard({
    super.key,
    required this.account,
    this.pocketsTotalCents = 0,
    required this.onEdit,
    required this.onAdjust,
    this.onAddCreditCard,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(account.colorHex);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              FinancesVisuals.iconForKey(account.iconKey),
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.name, style: AppTypography.titleMedium),
                Text(
                  pocketsTotalCents > 0
                      ? '${account.type.label} · +${MoneyFormatter.format(pocketsTotalCents, compactZeroDecimals: true)} apartados'
                      : account.type.label,
                  style: AppTypography.bodyMedium,
                ),
              ],
            ),
          ),
          Text(
            MoneyFormatter.format(account.balanceCents),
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
              if (v == 'add_credit') onAddCreditCard?.call();
              if (v == 'edit') onEdit();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'adjust', child: Text('Ajustar saldo')),
              if (onAddCreditCard != null)
                const PopupMenuItem(
                  value: 'add_credit',
                  child: Text('Agregar tarjeta de crédito'),
                ),
              const PopupMenuItem(value: 'edit', child: Text('Editar')),
            ],
          ),
        ],
      ),
    );
  }
}
