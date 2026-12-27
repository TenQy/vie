import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/providers/app_info_providers.dart';
import 'package:vie/core/screens/changelog_screen.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/ice_grouped_list.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/widgets/settings/backup_actions_helper.dart';
import 'package:vie/features/finances/presentation/screens/archived_items_screen.dart';
import 'package:vie/features/finances/presentation/screens/categories_screen.dart';
import 'package:vie/features/finances/presentation/screens/recurring_rules_screen.dart';

/// Hub screen for real, working Finances automation & configuration.
class FinancesSettingsScreen extends ConsumerWidget {
  const FinancesSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules =
        ref.watch(financeRecurringRulesProvider).valueOrNull ?? const [];
    final activeExpenses =
        rules.where((r) => r.isExpense && r.isActive).toList();
    final activeIncomes = rules.where((r) => r.isIncome && r.isActive).toList();
    final activeTransfers =
        rules.where((r) => r.isTransfer && r.isActive).toList();
    final expenseMonthly =
        activeExpenses.fold(0, (s, r) => s + r.monthlyEquivalentCents);
    final incomeMonthly =
        activeIncomes.fold(0, (s, r) => s + r.monthlyEquivalentCents);
    final transferMonthly =
        activeTransfers.fold(0, (s, r) => s + r.monthlyEquivalentCents);
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final expenseCats =
        categories.where((c) => c.type == CategoryType.expense).length;
    final incomeCats =
        categories.where((c) => c.type == CategoryType.income).length;
    final archivedAccounts =
        ref.watch(archivedAccountsProvider).valueOrNull ?? const [];
    final archivedPockets =
        ref.watch(archivedPocketsProvider).valueOrNull ?? const [];
    final hasArchived =
        archivedAccounts.isNotEmpty || archivedPockets.isNotEmpty;
    final allAccounts =
        ref.watch(allAccountsIncludingArchivedProvider).valueOrNull ?? const [];
    final txCount =
        (ref.watch(financeTransactionsProvider).valueOrNull ?? const []).length;
    final appVersion = ref.watch(currentAppVersionProvider);

    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: 'Ajustes',
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: AppColors.iceTextSoft,
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 40),
          children: [
            const IceSectionLabel('Fijos y recurrentes'),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: LucideIcons.repeat,
              accent: AppColors.iceLavender,
              title: 'Gastos fijos',
              subtitle: activeExpenses.isEmpty
                  ? 'Suscripciones, renta, servicios'
                  : '${activeExpenses.length} ${activeExpenses.length == 1 ? 'activo' : 'activos'} · ${MoneyFormatter.format(expenseMonthly, compactZeroDecimals: true)}/mes',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecurringRulesScreen(
                    mode: RecurringRuleMode.expense,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsRow(
              icon: LucideIcons.arrowLeftRight,
              accent: AppColors.iceBlue,
              title: 'Transferencias fijas',
              subtitle: activeTransfers.isEmpty
                  ? 'Recargas o ahorro automático'
                  : '${activeTransfers.length} ${activeTransfers.length == 1 ? 'activa' : 'activas'} · ${MoneyFormatter.format(transferMonthly, compactZeroDecimals: true)}/mes',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecurringRulesScreen(
                    mode: RecurringRuleMode.transfer,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsRow(
              icon: LucideIcons.briefcase,
              accent: AppColors.iceEmerald,
              title: 'Ingresos fijos',
              subtitle: activeIncomes.isEmpty
                  ? 'Sueldo semanal, quincenal o mensual'
                  : '${activeIncomes.length} ${activeIncomes.length == 1 ? 'activo' : 'activos'} · ${MoneyFormatter.format(incomeMonthly, compactZeroDecimals: true)}/mes',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecurringRulesScreen(
                    mode: RecurringRuleMode.income,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const IceSectionLabel('Organización'),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: LucideIcons.tags,
              accent: AppColors.iceBlue,
              title: 'Categorías',
              subtitle: '$expenseCats gastos · $incomeCats ingresos',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CategoriesScreen(),
                ),
              ),
            ),
            if (hasArchived) ...[
              const SizedBox(height: 10),
              _SettingsRow(
                icon: LucideIcons.archive,
                accent: AppColors.iceDebtAmber,
                title: 'Archivados',
                subtitle: _archivedSubtitle(
                  archivedAccounts.length,
                  archivedPockets.length,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ArchivedItemsScreen(),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            const IceSectionLabel('Respaldo local'),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: LucideIcons.upload,
              accent: AppColors.iceBlue,
              title: 'Exportar respaldo',
              subtitle:
                  '${allAccounts.length} ${allAccounts.length == 1 ? 'cuenta' : 'cuentas'} · $txCount ${txCount == 1 ? 'movimiento' : 'movimientos'} (.json)',
              onTap: () => exportFinancesBackup(context, ref),
            ),
            const SizedBox(height: 10),
            _SettingsRow(
              icon: LucideIcons.download,
              accent: AppColors.iceMint,
              title: 'Importar respaldo',
              subtitle: 'Restaurar desde un archivo .json',
              onTap: () => importFinancesBackup(context, ref),
            ),
            const SizedBox(height: 22),
            const IceSectionLabel('Acerca de'),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: LucideIcons.sparkles,
              accent: AppColors.iceBlue,
              title: 'Novedades',
              subtitle: 'Versión $appVersion',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ChangelogScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _archivedSubtitle(int accounts, int pockets) {
    final parts = <String>[
      if (accounts > 0) '$accounts ${accounts == 1 ? 'cuenta' : 'cuentas'}',
      if (pockets > 0) '$pockets ${pockets == 1 ? 'apartado' : 'apartados'}',
    ];
    return parts.join(' · ');
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.16),
              ),
              child: Icon(icon, size: 17, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              LucideIcons.chevronRight,
              size: 17,
              color: AppColors.iceTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
