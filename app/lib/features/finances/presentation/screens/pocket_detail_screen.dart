import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_goal_projection.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/screens/recurring_rules_screen.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_detail_actions.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/adjust_balance_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/credit_backing_toggle.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/pocket_auto_save_card.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/pocket_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/grouped_transactions_list.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';

/// Dedicated screen to view and manage a single pocket without stacked sheets.
class PocketDetailScreen extends ConsumerWidget {
  final String pocketId;

  const PocketDetailScreen({super.key, required this.pocketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final allTx = ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final recurringRules =
        ref.watch(financeRecurringRulesProvider).valueOrNull ?? const [];

    final pocket = pockets.where((p) => p.id == pocketId).firstOrNull;
    if (pocket == null) {
      return IceBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppHeader(title: 'Apartado', leading: _backButton(context)),
          body: const Center(child: Text('Apartado no encontrado o archivado.')),
        ),
      );
    }

    final parentName = accounts
            .where((a) => a.id == pocket.accountId)
            .firstOrNull
            ?.name ??
        'Cuenta';
    final accent = FinancesVisuals.parseColor(pocket.colorHex);
    final recentTx = allTx
        .where((t) =>
            t.sourcePocketId == pocket.id ||
            t.destinationPocketId == pocket.id)
        .take(20)
        .toList();
    final pocketSaveRules = recurringRules
        .where((r) => r.isTransfer && r.destinationPocketId == pocket.id)
        .toList();
    final projection = PocketGoalProjection.compute(
      pocket: pocket,
      recurringRules: pocketSaveRules,
    );

    final topPadding = MediaQuery.paddingOf(context).top + 58;
    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: pocket.name,
        leading: _backButton(context),
        actions: [
          IceArchiveAction(
            tooltip: 'Archivar apartado',
            onTap: () => _confirmArchive(context, ref, pocket),
          ),
          const SizedBox(width: 6),
        ],
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 6, 16, 40),
          children: [
            _PocketHeroCard(
              pocket: pocket,
              parentName: parentName,
              accent: accent,
              projection: projection,
            ),
            const SizedBox(height: 14),
            AccountDetailActions(
              items: [
                DetailActionItem(
                  icon: LucideIcons.arrowLeftRight,
                  label: 'Mover',
                  accent: accent,
                  onTap: () => showTransactionFormSheet(
                    context,
                    initialType: TransactionType.transfer,
                    preselectedSourcePocketId: pocket.id,
                  ),
                ),
                DetailActionItem(
                  icon: LucideIcons.slidersHorizontal,
                  label: 'Ajustar',
                  accent: AppColors.iceBlue,
                  onTap: () => showAdjustBalanceSheet(
                    context,
                    title: pocket.name,
                    currentBalanceCents: pocket.balanceCents,
                    isCredit: false,
                    pocketId: pocket.id,
                  ),
                ),
                DetailActionItem(
                  icon: LucideIcons.pencil,
                  label: 'Editar',
                  accent: AppColors.iceTextMuted,
                  onTap: () => showPocketFormSheet(
                    context,
                    existing: pocket,
                    showArchive: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CreditBackingCard(
              value: pocket.isCreditBacking,
              onChanged: (next) =>
                  _toggleCreditBacking(context, ref, pocket, next),
            ),
            const SizedBox(height: 10),
            PocketAutoSaveCard(
              pocket: pocket,
              rules: pocketSaveRules,
              onTap: () => _openAutoSave(context, pocket, pocketSaveRules),
            ),
            const SizedBox(height: 22),
            Text(
              'Movimientos',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.iceTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            if (recentTx.isEmpty)
              Text(
                'Sin movimientos registrados en este apartado.',
                style: AppTypography.bodyMedium,
              )
            else
              GroupedTransactionsList(
                transactions: recentTx,
                accounts: accounts,
                pockets: pockets,
                categories: categories,
              ),
          ],
        ),
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return IconButton(
      tooltip: 'Volver',
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(
        LucideIcons.chevronLeft,
        color: AppColors.iceTextSoft,
      ),
    );
  }

  Future<void> _openAutoSave(
    BuildContext context,
    PocketEntity pocket,
    List<RecurringRuleEntity> rules,
  ) async {
    final active = rules.where((r) => r.isActive).toList();
    if (active.length > 1) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const RecurringRulesScreen(
            mode: RecurringRuleMode.transfer,
          ),
        ),
      );
      return;
    }
    await showRecurringRuleFormSheet(
      context,
      mode: RecurringRuleMode.transfer,
      existing: active.firstOrNull ?? rules.firstOrNull,
      preselectedTitle: 'Ahorro ${pocket.name}',
      preselectedSourceAccountId: pocket.accountId,
      preselectedDestinationPocketId: pocket.id,
    );
  }

  Future<void> _toggleCreditBacking(
    BuildContext context,
    WidgetRef ref,
    PocketEntity pocket,
    bool next,
  ) async {
    await HapticFeedback.selectionClick();
    if (!context.mounted) return;
    await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).savePocket(
            pocket.copyWith(isCreditBacking: next, updatedAt: DateTime.now()),
          ),
      fallbackMessage: 'No se pudo actualizar el respaldo de crédito.',
    );
  }

  Future<void> _confirmArchive(
    BuildContext context,
    WidgetRef ref,
    PocketEntity pocket,
  ) async {
    final ok = await showIceConfirmDialog(
      context,
      title: 'Archivar apartado',
      message:
          '¿Archivar "${pocket.name}"? Su saldo dejará de sumarse en Apartados.',
      confirmLabel: 'Archivar',
    );
    if (!ok || !context.mounted) return;
    final repo = ref.read(financesRepositoryProvider);
    final archived = await runSafeAction(
      context,
      () => repo.archivePocket(pocket.id),
      fallbackMessage: 'No se pudo archivar el apartado.',
    );
    if (!archived || !context.mounted) return;
    showIceToast(
      context,
      message: 'Archivado: ${pocket.name}',
      icon: LucideIcons.archive,
      accent: AppColors.iceBlue,
      duration: const Duration(milliseconds: 4000),
      actionLabel: 'Deshacer',
      onAction: () => runDetachedAction(
        () => repo.restorePocket(pocket.id),
        debugLabel: 'undo archive pocket',
      ),
    );
    Navigator.of(context).pop();
  }
}

class _PocketHeroCard extends StatelessWidget {
  final PocketEntity pocket;
  final String parentName;
  final Color accent;
  final PocketGoalProjection? projection;

  const _PocketHeroCard({
    required this.pocket,
    required this.parentName,
    required this.accent,
    this.projection,
  });

  @override
  Widget build(BuildContext context) {
    final progress = pocket.goalProgress;
    final goal = pocket.goalCents;
    final remaining = goal == null ? null : goal - pocket.balanceCents;

    return AccountGlassSurface(
      accent: accent,
      watermarkIcon: FinancesVisuals.iconForKey(pocket.iconKey),
      borderRadius: 24,
      gradientStrength: 0.24,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pocket.isCreditBacking
                ? '$parentName · Respaldo TDC'
                : parentName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(color: accent),
          ),
          const SizedBox(height: 6),
          MoneyText(
            pocket.balanceCents,
            style: AppTypography.moneyHero.copyWith(
              color: AppColors.iceTextPrimary,
            ),
          ),
          if (progress != null && goal != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MoneyText(
                  goal,
                  prefix: 'Meta ',
                  compactZeroDecimals: true,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.iceTextSoft,
                  ),
                ),
                if (remaining != null && remaining > 0)
                  MoneyText(
                    remaining,
                    prefix: 'Faltan ',
                    compactZeroDecimals: true,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                    ),
                  )
                else
                  Text(
                    'Meta alcanzada',
                    style: AppTypography.labelSmall.copyWith(color: accent),
                  ),
              ],
            ),
            if (projection != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    LucideIcons.calendarCheck2,
                    size: 13,
                    color: AppColors.iceMint.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatProjection(projection!),
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextSoft,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _formatProjection(PocketGoalProjection p) {
    final month =
        DateHelpers.getMonthName(p.estimatedDate.month).substring(0, 3);
    final date = '${p.estimatedDate.day} $month ${p.estimatedDate.year}';
    final countLabel =
        p.depositsCount == 1 ? '1 aporte' : '${p.depositsCount} aportes';
    return 'Meta aprox. $date · $countLabel';
  }
}
