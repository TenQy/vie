import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/ice_background.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/category_breakdown.dart';
import '../../domain/entities/transaction_entity.dart';
import '../controllers/finances_providers.dart';
import '../utils/finances_visuals.dart';
import '../widgets/accounts/account_glass_surface.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import '../widgets/shared/transaction_tile.dart';
import '../widgets/transactions/category_donut_chart.dart';

/// Monthly spending/income breakdown with interactive pastel donut chart.
class MonthBreakdownScreen extends ConsumerStatefulWidget {
  final DateTime month;

  const MonthBreakdownScreen({super.key, required this.month});

  @override
  ConsumerState<MonthBreakdownScreen> createState() =>
      _MonthBreakdownScreenState();
}

class _MonthBreakdownScreenState extends ConsumerState<MonthBreakdownScreen> {
  bool _forExpenses = true;
  String? _selectedKey;

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final allTx =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];

    final breakdown = CategoryBreakdown.compute(
      transactions: allTx,
      categories: categories,
      month: widget.month,
      forExpenses: _forExpenses,
    );

    final validCategoryIds = {for (final c in categories) c.id};
    final filteredTx = _selectedKey == null
        ? const <TransactionEntity>[]
        : allTx.where((tx) {
            if (tx.occurredAt.year != widget.month.year ||
                tx.occurredAt.month != widget.month.month) {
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
            return key == _selectedKey;
          }).toList();

    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: DateHelpers.formatMonthYear(widget.month),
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
            const SizedBox(height: 18),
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
                  selectedKey: _selectedKey,
                  forExpenses: _forExpenses,
                  onSelect: (key) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedKey = key);
                  },
                ),
              ),
              const SizedBox(height: 20),
              for (final entry in breakdown.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _CategoryBreakdownTile(
                    entry: entry,
                    isSelected: _selectedKey == entry.key,
                    isDimmed:
                        _selectedKey != null && _selectedKey != entry.key,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedKey =
                            _selectedKey == entry.key ? null : entry.key;
                      });
                    },
                  ),
                ),
              if (filteredTx.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Movimientos en ${breakdown.entries.firstWhere((e) => e.key == _selectedKey).label}',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.iceTextPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final tx in filteredTx)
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
          ],
        ),
      ),
    );
  }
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
  final bool isSelected;
  final bool isDimmed;
  final VoidCallback onTap;

  const _CategoryBreakdownTile({
    required this.entry,
    required this.isSelected,
    required this.isDimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(entry.colorHex);
    final pct = (entry.ratio * 100).toStringAsFixed(entry.ratio >= 0.1 ? 0 : 1);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: isDimmed ? 0.50 : 1.0,
      child: GestureDetector(
        onTap: onTap,
        child: AccountGlassSurface(
          accent: accent,
          watermarkIcon: FinancesVisuals.iconForKey(entry.iconKey),
          gradientStrength: isSelected ? 0.24 : 0.14,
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
      ),
    );
  }
}
