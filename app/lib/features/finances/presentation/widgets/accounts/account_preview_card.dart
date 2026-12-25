import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../utils/finances_visuals.dart';

/// Compact live preview of how the account or credit card will look.
class AccountPreviewCard extends StatelessWidget {
  final String name;
  final AccountType type;
  final String colorHex;
  final int balanceCents;
  final int? limitCents;

  const AccountPreviewCard({
    super.key,
    required this.name,
    required this.type,
    required this.colorHex,
    required this.balanceCents,
    this.limitCents,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(colorHex);
    final isCredit = type == AccountType.credit;
    final displayName = name.trim().isEmpty
        ? _placeholderFor(type)
        : name.trim();
    final ratio = isCredit && limitCents != null && limitCents! > 0
        ? (balanceCents / limitCents!).clamp(0.0, 1.0)
        : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.22),
            const Color(0xFF0F1928).withValues(alpha: 0.85),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 0.85,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  FinancesVisuals.defaultIconForAccountType(type),
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.iceTextPrimary,
                      ),
                    ),
                    Text(
                      type.label,
                      style: AppTypography.labelSmall.copyWith(
                        color: accent.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              if (type != AccountType.institution)
                MoneyText(
                  balanceCents,
                  style: AppTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isCredit
                        ? const Color(0xFFEFC999)
                        : AppColors.iceTextPrimary,
                  ),
                ),
            ],
          ),
          if (isCredit && limitCents != null && limitCents! > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Deuda actual',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                MoneyText(
                  limitCents! - balanceCents,
                  prefix: 'Disp. ',
                  compactZeroDecimals: true,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.iceTextSoft,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _placeholderFor(AccountType type) {
    return switch (type) {
      AccountType.cash => 'Efectivo',
      AccountType.institution => 'Banco o app',
      AccountType.debit => 'Débito',
      AccountType.prepaid => 'Prepago',
      AccountType.credit => 'Tarjeta de crédito',
    };
  }
}
