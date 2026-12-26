import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/empty_state.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_search.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/screens/day_history_screen.dart';
import 'package:vie/features/finances/presentation/screens/month_breakdown_screen.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_tile.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/month_picker_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/month_summary_banner.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/transaction_filter_bar.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  static const _maxPreviewDays = 3;
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  TransactionType? _filterType;
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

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

    final monthFiltered = allTx.where((tx) {
      final sameMonth = tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month;
      if (!sameMonth) return false;
      if (_filterType != null && tx.type != _filterType) return false;
      return true;
    }).toList();

    final query = _searchCtrl.text.trim();
    final isQueryActive = _searching && query.isNotEmpty;
    final filtered = isQueryActive
        ? TransactionSearch.search(
            transactions: monthFiltered,
            query: query,
            extraTextFor: (tx) {
              final catName = categories
                      .where((c) => c.id == tx.categoryId)
                      .firstOrNull
                      ?.name ??
                  '';
              final src = MoneyEndpoint.resolveLabel(
                accountId: tx.sourceAccountId,
                pocketId: tx.sourcePocketId,
                accounts: accounts,
                pockets: pockets,
                includeParent: true,
              );
              final dst = MoneyEndpoint.resolveLabel(
                accountId: tx.destinationAccountId,
                pocketId: tx.destinationPocketId,
                accounts: accounts,
                pockets: pockets,
                includeParent: true,
              );
              return '$catName $src $dst';
            },
          )
        : monthFiltered;

    final grouped = isQueryActive
        ? const <DateTime, List<TransactionEntity>>{}
        : _groupByDay(filtered);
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
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _searching
                ? _InlineSearchField(
                    key: const ValueKey('tx_search_bar'),
                    controller: _searchCtrl,
                    focusNode: _searchFocus,
                    onChanged: (_) => setState(() {}),
                    onClose: () {
                      _searchFocus.unfocus();
                      setState(() {
                        _searchCtrl.clear();
                        _searching = false;
                      });
                    },
                  )
                : Row(
                    key: const ValueKey('tx_filter_row'),
                    children: [
                      Expanded(
                        child: TransactionFilterBar(
                          selectedType: _filterType,
                          onSelected: (type) =>
                              setState(() => _filterType = type),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () async {
                          await HapticFeedback.selectionClick();
                          if (!mounted) return;
                          setState(() => _searching = true);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _searchFocus.requestFocus();
                          });
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.05),
                            border: Border.all(
                              color:
                                  AppColors.frostMist.withValues(alpha: 0.12),
                              width: 0.75,
                            ),
                          ),
                          child: const Icon(
                            LucideIcons.search,
                            size: 16,
                            color: AppColors.iceTextSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          if (isQueryActive) ...[
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 28),
                child: Text(
                  'Sin coincidencias para "$query".',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium,
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 8),
                child: Text(
                  '${filtered.length} ${filtered.length == 1 ? 'resultado' : 'resultados'}',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.iceTextMuted,
                    fontSize: 11.5,
                  ),
                ),
              ),
              for (final tx in filtered)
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
          ] else if (previewEntries.isEmpty)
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

class _InlineSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  const _InlineSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.055),
        border: Border.all(
          color: AppColors.iceBlue.withValues(alpha: 0.36),
          width: 0.85,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.search,
            size: 15,
            color: AppColors.iceBlue,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 13.5,
                color: AppColors.iceTextPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Buscar concepto, cuenta o categoría...',
                hintStyle: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextMuted,
                  fontSize: 12,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                LucideIcons.x,
                size: 15,
                color: AppColors.iceTextMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
