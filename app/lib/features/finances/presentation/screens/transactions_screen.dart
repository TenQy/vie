import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/empty_state.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_tile.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/month_picker_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/month_summary_banner.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/transaction_filter_bar.dart';
import 'package:vie/features/finances/presentation/screens/day_history_screen.dart';
import 'package:vie/features/finances/presentation/screens/month_breakdown_screen.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  static const _maxPreviewDays = 3;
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
    final months = availableFinanceMonths(allTx);
    final countsByMonth = transactionCountsByMonth(allTx);
    final normalizedMonth = DateTime(month.year, month.month);
    final monthIndex = months.indexOf(normalizedMonth);
    final canPrev = monthIndex > 0;
    final canNext = monthIndex >= 0 && monthIndex < months.length - 1;

    final filtered = allTx.where((tx) {
      final sameMonth = tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month;
      if (!sameMonth) return false;
      if (_filterType != null && tx.type != _filterType) return false;
      return true;
    }).toList();

    final grouped = _groupByDay(filtered);
    final previewEntries = grouped.entries.take(_maxPreviewDays).toList();
    final hasMoreDays = grouped.length > _maxPreviewDays;
    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceScrollHeaderScaffold(
      title: 'Movimientos',
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 112),
        children: [
          MonthSummaryBanner(
            month: month,
            summary: summary,
            canPreviousMonth: canPrev,
            canNextMonth: canNext,
            onPreviousMonth: () {
              if (canPrev) {
                ref.read(selectedFinanceMonthProvider.notifier).state =
                    months[monthIndex - 1];
              }
            },
            onNextMonth: () {
              if (canNext) {
                ref.read(selectedFinanceMonthProvider.notifier).state =
                    months[monthIndex + 1];
              }
            },
            onPickMonth: months.length > 1
                ? () => _pickMonth(months, normalizedMonth, countsByMonth)
                : null,
            onOpenBreakdown: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MonthBreakdownScreen(month: month),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TransactionFilterBar(
            selectedType: _filterType,
            onSelected: (type) => setState(() => _filterType = type),
          ),
          const SizedBox(height: 12),
          if (previewEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: EmptyState(
                icon: LucideIcons.scrollText,
                title: 'Sin movimientos',
                description:
                    'Cuando anotes un gasto o ingreso aparecerá aquí.',
              ),
            )
          else ...[
            for (final entry in previewEntries) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openDayHistory(entry.key),
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateHelpers.formatDayHeader(entry.key),
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.iceTextSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 14,
                        color: AppColors.iceTextMuted,
                      ),
                    ],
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
            if (hasMoreDays || previewEntries.isNotEmpty) ...[
              const SizedBox(height: 6),
              Center(
                child: IceGhostButton(
                  icon: LucideIcons.calendarDays,
                  label: hasMoreDays
                      ? 'Explorar días (${grouped.length})'
                      : 'Ver por día',
                  onTap: () => _openDayHistory(previewEntries.first.key),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _openDayHistory(DateTime day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DayHistoryScreen(
          initialDay: day,
          filterType: _filterType,
        ),
      ),
    );
  }

  Future<void> _pickMonth(
    List<DateTime> months,
    DateTime current,
    Map<DateTime, int> countsByMonth,
  ) async {
    final picked = await showMonthPickerSheet(
      context,
      months: months,
      selectedMonth: current,
      countsByMonth: countsByMonth,
    );
    if (picked != null && mounted) {
      ref.read(selectedFinanceMonthProvider.notifier).state = picked;
    }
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
