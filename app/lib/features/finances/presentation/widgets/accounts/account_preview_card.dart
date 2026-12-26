import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';

/// Compact live preview reusing AccountGlassSurface for 1:1 parity with Cuentas.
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

    return AccountGlassSurface(
      accent: accent,
      watermarkIcon: FinancesVisuals.defaultIconForAccountType(type),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          type.label,
                          style: AppTypography.labelSmall.copyWith(
                            color: accent.withValues(alpha: 0.92),
                            letterSpacing: 0.25,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleLarge.copyWith(
                        fontSize: 18,
                        color: AppColors.iceTextPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (type != AccountType.institution)
                MoneyText(
                  balanceCents,
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: isCredit
                        ? AppColors.iceDebtAmber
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
                    color: AppColors.iceTextMuted,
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

  String _placeholderFor(AccountType type) => switch (type) {
        AccountType.cash => 'Efectivo',
        AccountType.institution => 'Banco o app',
        AccountType.debit => 'Débito',
        AccountType.prepaid => 'Prepago',
        AccountType.credit => 'Tarjeta de crédito',
      };
}
