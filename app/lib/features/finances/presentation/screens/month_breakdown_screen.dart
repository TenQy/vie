import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/ice_grouped_list.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_breakdown.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';
import 'package:vie/features/finances/presentation/widgets/shared/grouped_transactions_list.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/category_donut_chart.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/month_picker_sheet.dart';

/// Monthly spending/income breakdown with interactive donut, bounded month
/// switcher, and inline category drill-down (grouped by concept or by day).
class MonthBreakdownScreen extends ConsumerStatefulWidget {
  final DateTime month;

  const MonthBreakdownScreen({super.key, required this.month});

  @override
  ConsumerState<MonthBreakdownScreen> createState() =>
      _MonthBreakdownScreenState();
}

class _MonthBreakdownScreenState extends ConsumerState<MonthBreakdownScreen> {
  late DateTime _month;
  bool _forExpenses = true;
  bool _groupByConcept = true;
  String? _selectedKey;
  String? _selectedConceptKey;

  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.month.year, widget.month.month);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final allTx =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];

    final months = availableFinanceMonths(allTx);
    final countsByMonth = transactionCountsByMonth(allTx);

    final breakdown = CategoryBreakdown.compute(
      transactions: allTx,
      categories: categories,
      month: _month,
      forExpenses: _forExpenses,
    );

    final validCategoryIds = {for (final c in categories) c.id};
    final selectedEntry = _selectedKey == null
        ? null
        : breakdown.entries.where((e) => e.key == _selectedKey).firstOrNull;
    final filteredTx = selectedEntry == null
        ? const <TransactionEntity>[]
        : allTx.where((tx) {
            if (tx.occurredAt.year != _month.year ||
                tx.occurredAt.month != _month.month) {
              return false;
            }
            final matchesType = _forExpenses
                ? (tx.type == TransactionType.expense ||
                    tx.type == TransactionType.refund)
                : tx.type == TransactionType.income;
            if (!matchesType) return false;
            final key = tx.categoryId != null &&
                    validCategoryIds.contains(tx.categoryId)
                ? tx.categoryId!
                : '__uncategorized__';
            return key == selectedEntry.key;
          }).toList();

    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: DateHelpers.formatMonthYear(_month),
        onTitleTap: months.length > 1
            ? () async {
                await HapticFeedback.selectionClick();
                if (!context.mounted) return;
                final picked = await showMonthPickerSheet(
                  context,
                  months: months,
                  selectedMonth: _month,
                  countsByMonth: countsByMonth,
                );
                if (picked != null && mounted) _selectMonth(picked);
              }
            : null,
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: AppColors.iceTextSoft,
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 6, 16, 40),
          children: [
            _ModeToggle(
              forExpenses: _forExpenses,
              onChanged: (next) {
                HapticFeedback.selectionClick();
                setState(() {
                  _forExpenses = next;
                  _selectedKey = null;
                });
              },
            ),
            const SizedBox(height: 16),
            if (breakdown.entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 56),
                child: Text(
                  _forExpenses
                      ? 'Sin gastos registrados en este mes.'
                      : 'Sin ingresos registrados en este mes.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium,
                ),
              )
            else ...[
              Center(
                child: CategoryDonutChart(
                  breakdown: breakdown,
                  selectedKey: selectedEntry?.key,
                  forExpenses: _forExpenses,
                  onSelect: (key) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedKey = key;
                      _selectedConceptKey = null;
                    });
                  },
                ),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: selectedEntry == null
                    ? Column(
                        key: const ValueKey('cat_list'),
                        children: [
                          for (final entry in breakdown.entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CategoryBreakdownTile(
                                entry: entry,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedKey = entry.key);
                                },
                              ),
                            ),
                        ],
                      )
                    : _CategoryDetailSection(
                        key: ValueKey('cat_${selectedEntry.key}'),
                        entry: selectedEntry,
                        transactions: filteredTx,
                        groupByConcept: _groupByConcept,
                        selectedConceptKey: _selectedConceptKey,
                        onToggleGroup: (val) => setState(() {
                          _groupByConcept = val;
                          _selectedConceptKey = null;
                        }),
                        onSelectConcept: (key) =>
                            setState(() => _selectedConceptKey = key),
                        onBack: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (_selectedConceptKey != null) {
                              _selectedConceptKey = null;
                            } else {
                              _selectedKey = null;
                            }
                          });
                        },
                        accounts: accounts,
                        pockets: pockets,
                        categories: categories,
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _selectMonth(DateTime next) {
    setState(() {
      _month = DateTime(next.year, next.month);
      _selectedKey = null;
      _selectedConceptKey = null;
    });
    ref.read(selectedFinanceMonthProvider.notifier).state = _month;
  }
}

class _CategoryDetailSection extends StatelessWidget {
  final CategoryBreakdownEntry entry;
  final List<TransactionEntity> transactions;
  final bool groupByConcept;
  final String? selectedConceptKey;
  final ValueChanged<bool> onToggleGroup;
  final ValueChanged<String?> onSelectConcept;
  final VoidCallback onBack;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<CategoryEntity> categories;

  const _CategoryDetailSection({
    super.key,
    required this.entry,
    required this.transactions,
    required this.groupByConcept,
    required this.selectedConceptKey,
    required this.onToggleGroup,
    required this.onSelectConcept,
    required this.onBack,
    required this.accounts,
    required this.pockets,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(entry.colorHex);
    final concepts = _groupByTitle(transactions);
    final canGroup = concepts.length < transactions.length;
    final selectedConcept = selectedConceptKey == null
        ? null
        : concepts.where((c) => c.key == selectedConceptKey).firstOrNull;
    final visibleTx = selectedConcept == null
        ? transactions
        : transactions
            .where((tx) => tx.title.trim().toLowerCase() == selectedConcept.key)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBack,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.chevronLeft,
                      size: 17,
                      color: AppColors.iceTextSoft,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      selectedConcept?.title ?? entry.label,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.iceTextPrimary,
                        fontSize: 15.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            if (canGroup && selectedConcept == null)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onToggleGroup(!groupByConcept);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(
                      color: AppColors.frostMist.withValues(alpha: 0.12),
                      width: 0.7,
                    ),
                  ),
                  child: Text(
                    groupByConcept ? 'Por día' : 'Conceptos',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11,
                      color: AppColors.iceTextSoft,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (canGroup && groupByConcept && selectedConcept == null)
          IceGroupedList(
            dividerIndent: 14,
            children: [
              for (final item in concepts)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelectConcept(item.key);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyLarge.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.iceTextPrimary,
                                ),
                              ),
                              Text(
                                '${item.count} ${item.count == 1 ? 'registro' : 'registros'}',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 11,
                                  color: AppColors.iceTextMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        MoneyText(
                          item.totalCents,
                          compactZeroDecimals: true,
                          style: AppTypography.bodyLarge.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 15,
                          color: AppColors.iceTextMuted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          )
        else
          GroupedTransactionsList(
            transactions: visibleTx,
            accounts: accounts,
            pockets: pockets,
            categories: categories,
          ),
      ],
    );
  }

  List<_ConceptGroup> _groupByTitle(List<TransactionEntity> items) {
    final map = <String, _ConceptGroup>{};
    for (final tx in items) {
      final key = tx.title.trim().toLowerCase();
      final delta =
          tx.type == TransactionType.refund ? -tx.amountCents : tx.amountCents;
      final existing = map[key];
      if (existing == null) {
        map[key] = _ConceptGroup(
          key: key,
          title: tx.title.trim(),
          totalCents: delta,
          count: 1,
        );
      } else {
        map[key] = _ConceptGroup(
          key: key,
          title: existing.title,
          totalCents: existing.totalCents + delta,
          count: existing.count + 1,
        );
      }
    }
    return map.values.toList()
      ..sort((a, b) => b.totalCents.compareTo(a.totalCents));
  }
}

class _ConceptGroup {
  final String key;
  final String title;
  final int totalCents;
  final int count;

  const _ConceptGroup({
    required this.key,
    required this.title,
    required this.totalCents,
    required this.count,
  });
}

class _ModeToggle extends StatelessWidget {
  final bool forExpenses;
  final ValueChanged<bool> onChanged;

  const _ModeToggle({required this.forExpenses, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.045),
        border: Border.all(
          color: AppColors.frostMist.withValues(alpha: 0.10),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleSegment(
              label: 'Gastos',
              accent: AppColors.iceCoral,
              isSelected: forExpenses,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _ToggleSegment(
              label: 'Ingresos',
              accent: AppColors.iceEmerald,
              isSelected: !forExpenses,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleSegment extends StatelessWidget {
  final String label;
  final Color accent;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToggleSegment({
    required this.label,
    required this.accent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color:
              isSelected ? accent.withValues(alpha: 0.22) : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? accent.withValues(alpha: 0.50)
                : Colors.transparent,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
          ),
        ),
      ),
    );
  }
}

class _CategoryBreakdownTile extends StatelessWidget {
  final CategoryBreakdownEntry entry;
  final VoidCallback onTap;

  const _CategoryBreakdownTile({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(entry.colorHex);
    final pct = (entry.ratio * 100).toStringAsFixed(entry.ratio >= 0.1 ? 0 : 1);

    return GestureDetector(
      onTap: onTap,
      child: AccountGlassSurface(
        accent: accent,
        watermarkIcon: FinancesVisuals.iconForKey(entry.iconKey),
        gradientStrength: 0.14,
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  FinancesVisuals.iconForKey(entry.iconKey),
                  size: 16,
                  color: accent,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextPrimary,
                    ),
                  ),
                ),
                Text(
                  '$pct%',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.iceTextMuted,
                  ),
                ),
                const SizedBox(width: 10),
                MoneyText(
                  entry.totalCents,
                  compactZeroDecimals: true,
                  style: AppTypography.titleMedium.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.iceTextPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: entry.ratio.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
