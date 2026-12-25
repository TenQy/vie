import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../shared/transaction_form_sheet.dart';
import '../shared/transaction_tile.dart';

/// Frosted segmented pill switcher synced smoothly to a 2-tab [TabController].
class AccountDetailSectionBar extends StatelessWidget {
  final TabController controller;
  final int cardsCount;
  final int pocketsCount;
  final Color accent;

  const AccountDetailSectionBar({
    super.key,
    required this.controller,
    required this.cardsCount,
    required this.pocketsCount,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final animation = controller.animation;
    return Container(
      height: 42,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.045),
        border: Border.all(
          color: AppColors.frostMist.withValues(alpha: 0.11),
          width: 0.8,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / 2;
          return AnimatedBuilder(
            animation: animation ?? controller,
            builder: (context, _) {
              final raw = animation?.value ?? controller.index.toDouble();
              final t = raw.clamp(0.0, 1.0);
              return Stack(
                children: [
                  Positioned(
                    left: t * pillWidth,
                    top: 0,
                    bottom: 0,
                    width: pillWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accent.withValues(alpha: 0.24),
                            AppColors.iceArcticSteel.withValues(alpha: 0.14),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.frostMist.withValues(alpha: 0.26),
                          width: 0.75,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _TabPillLabel(
                          label: 'Tarjetas',
                          count: cardsCount,
                          selection: 1.0 - t,
                          onTap: () => _select(0),
                        ),
                      ),
                      Expanded(
                        child: _TabPillLabel(
                          label: 'Apartados',
                          count: pocketsCount,
                          selection: t,
                          onTap: () => _select(1),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _select(int index) {
    if (controller.index == index) return;
    HapticFeedback.selectionClick();
    controller.animateTo(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }
}

class _TabPillLabel extends StatelessWidget {
  final String label;
  final int count;
  final double selection;
  final VoidCallback onTap;

  const _TabPillLabel({
    required this.label,
    required this.count,
    required this.selection,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = Color.lerp(
      AppColors.iceTextMuted,
      AppColors.iceTextPrimary,
      selection,
    )!;
    final countColor = Color.lerp(
      AppColors.iceTextMuted.withValues(alpha: 0.65),
      AppColors.iceBlue,
      selection,
    )!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12.5,
                fontWeight: selection > 0.5 ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Text(
                '$count',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: countColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Section header with title and compact `+` action link.
class AccountDetailSectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const AccountDetailSectionHeader({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.iceTextPrimary,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.iceBlue,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable recent movements list used across cards, pockets, and detail views.
class AccountMovementsSection extends StatelessWidget {
  final List<TransactionEntity> transactions;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<CategoryEntity> categories;
  final String emptyMessage;

  const AccountMovementsSection({
    super.key,
    required this.transactions,
    required this.accounts,
    required this.pockets,
    required this.categories,
    this.emptyMessage = 'Sin movimientos registrados todavía.',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Últimos movimientos',
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.iceTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (transactions.isEmpty)
          Text(emptyMessage, style: AppTypography.bodyMedium)
        else
          for (final tx in transactions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TransactionTile(
                transaction: tx,
                accounts: accounts,
                pockets: pockets,
                categories: categories,
                onTap: () => showTransactionFormSheet(context, existing: tx),
              ),
            ),
      ],
    );
  }
}
