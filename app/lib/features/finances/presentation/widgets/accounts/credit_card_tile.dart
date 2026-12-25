import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/account_entity.dart';
import '../../utils/finances_visuals.dart';

class CreditCardTile extends StatelessWidget {
  final AccountEntity card;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;
  final VoidCallback onPay;

  const CreditCardTile({
    super.key,
    required this.card,
    required this.onEdit,
    required this.onAdjust,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(card.colorHex);
    final limit = card.creditLimitCents ?? 0;
    final ratio = card.creditUtilization.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.creditCard, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(card.name, style: AppTypography.titleMedium),
              ),
              TextButton(onPressed: onPay, child: const Text('Pagar')),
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
                  PopupMenuItem(value: 'adjust', child: Text('Ajustar deuda')),
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Usado: ${MoneyFormatter.format(card.balanceCents)}',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Límite: ${MoneyFormatter.format(limit, compactZeroDecimals: true)}',
                style: AppTypography.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(
                ratio > 0.7 ? AppColors.error : color,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Disponible: ${MoneyFormatter.format(card.availableCreditCents)}',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
