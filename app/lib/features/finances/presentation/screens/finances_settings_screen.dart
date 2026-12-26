import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/ice_background.dart';
import '../../domain/entities/category_entity.dart';
import '../controllers/finances_providers.dart';
import '../widgets/settings/backup_actions_helper.dart';
import 'archived_items_screen.dart';
import 'categories_screen.dart';
import 'recurring_rules_screen.dart';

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
    final expenseMonthly =
        activeExpenses.fold(0, (s, r) => s + r.monthlyEquivalentCents);
    final incomeMonthly =
        activeIncomes.fold(0, (s, r) => s + r.monthlyEquivalentCents);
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
            const _SectionHeader('Fijos y recurrentes'),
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
                  builder: (_) => const RecurringRulesScreen(forIncome: false),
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
                  builder: (_) => const RecurringRulesScreen(forIncome: true),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const _SectionHeader('Organización'),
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
            const _SectionHeader('Respaldo local'),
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

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.iceTextMuted,
          letterSpacing: 0.6,
        ),
      ),
    );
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
