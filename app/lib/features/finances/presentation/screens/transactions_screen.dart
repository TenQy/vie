import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/transaction_entity.dart';
import '../controllers/finances_providers.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import '../widgets/shared/transaction_tile.dart';
import '../widgets/transactions/month_summary_banner.dart';
import '../widgets/transactions/transaction_filter_bar.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  TransactionType? _filterType;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedFinanceMonthProvider);
    final summary = ref.watch(financesSummaryProvider);
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final allTx =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];

    final filtered = allTx.where((tx) {
      final sameMonth = tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month;
      if (!sameMonth) return false;
      if (_filterType != null && tx.type != _filterType) return false;
      return true;
    }).toList();

    final grouped = _groupByDay(filtered);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const AppHeader(
        title: 'Movimientos',
        subtitle: 'Historial mensual agrupado por día',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          MonthSummaryBanner(
            month: month,
            summary: summary,
            onPreviousMonth: () => _shiftMonth(-1),
            onNextMonth: () => _shiftMonth(1),
          ),
          const SizedBox(height: 12),
          TransactionFilterBar(
            selectedType: _filterType,
            onSelected: (type) => setState(() => _filterType = type),
          ),
          const SizedBox(height: 12),
          if (grouped.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: EmptyState(
                icon: LucideIcons.receipt,
                title: 'Sin movimientos',
                description: 'No hay registros en este mes con el filtro actual.',
              ),
            )
          else
            for (final entry in grouped.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 8),
                child: Text(
                  DateHelpers.formatDayHeader(entry.key),
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              for (final tx in entry.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TransactionTile(
                    transaction: tx,
                    accounts: accounts,
                    pockets: pockets,
                    categories: categories,
                    onTap: () =>
                        showTransactionFormSheet(context, existing: tx),
                  ),
                ),
            ],
        ],
      ),
    );
  }

  void _shiftMonth(int delta) {
    final current = ref.read(selectedFinanceMonthProvider);
    ref.read(selectedFinanceMonthProvider.notifier).state =
        DateTime(current.year, current.month + delta);
  }

  Map<DateTime, List<TransactionEntity>> _groupByDay(
    List<TransactionEntity> items,
  ) {
    final map = <DateTime, List<TransactionEntity>>{};
    for (final tx in items) {
      final key = DateTime(
        tx.occurredAt.year,
        tx.occurredAt.month,
        tx.occurredAt.day,
      );
      map.putIfAbsent(key, () => []).add(tx);
    }
    return map;
  }
}
