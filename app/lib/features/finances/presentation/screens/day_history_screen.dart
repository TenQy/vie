import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/ice_background.dart';
import '../../../../core/widgets/ice_bottom_sheet.dart';
import '../../../../core/widgets/ice_date_picker_panel.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/transaction_entity.dart';
import '../controllers/finances_providers.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import '../widgets/shared/transaction_tile.dart';

/// Full-screen horizontal swipeable view browsing movements day by day.
class DayHistoryScreen extends ConsumerStatefulWidget {
  final DateTime initialDay;
  final TransactionType? filterType;

  const DayHistoryScreen({
    super.key,
    required this.initialDay,
    this.filterType,
  });

  @override
  ConsumerState<DayHistoryScreen> createState() => _DayHistoryScreenState();
}

class _DayHistoryScreenState extends ConsumerState<DayHistoryScreen> {
  late PageController _pageController;
  final ScrollController _stripController = ScrollController();
  late DateTime _selectedDay;
  bool _controllerReady = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime(
      widget.initialDay.year,
      widget.initialDay.month,
      widget.initialDay.day,
    );
  }

  @override
  void dispose() {
    if (_controllerReady) _pageController.dispose();
    _stripController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final allTx =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];

    final filtered = widget.filterType == null
        ? allTx
        : allTx.where((t) => t.type == widget.filterType).toList();
    final grouped = <DateTime, List<TransactionEntity>>{};
    for (final tx in filtered) {
      final day =
          DateTime(tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day);
      grouped.putIfAbsent(day, () => []).add(tx);
    }

    grouped.putIfAbsent(_selectedDay, () => const []);
    final days = grouped.keys.toList()..sort((a, b) => a.compareTo(b));
    final currentIndex = days.indexOf(_selectedDay).clamp(0, days.length - 1);

    if (!_controllerReady) {
      _pageController = PageController(initialPage: currentIndex);
      _controllerReady = true;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _scrollStripTo(currentIndex));
    }

    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: _shortTitle(_selectedDay),
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: AppColors.iceTextSoft,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Elegir fecha',
            onPressed: () => _openDateJump(days),
            icon: const Icon(
              LucideIcons.calendar,
              size: 19,
              color: AppColors.iceTextSoft,
            ),
          ),
        ],
        body: Column(
          children: [
            SizedBox(height: topPadding + 2),
            _DayStrip(
              controller: _stripController,
              days: days,
              selectedIndex: currentIndex,
              onSelect: (index) => _animateTo(index),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: days.length,
                onPageChanged: (index) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDay = days[index]);
                  _scrollStripTo(index);
                },
                itemBuilder: (_, index) {
                  final items = grouped[days[index]] ?? const [];
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                    children: [
                      _DayStatsStrip(items: items),
                      const SizedBox(height: 16),
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Text(
                            'Sin movimientos registrados este día.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMedium,
                          ),
                        )
                      else
                        for (final tx in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TransactionTile(
                              transaction: tx,
                              accounts: accounts,
                              pockets: pockets,
                              categories: categories,
                              onTap: () => showTransactionFormSheet(
                                context,
                                existing: tx,
                              ),
                            ),
                          ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortTitle(DateTime day) {
    final full = DateHelpers.formatDayHeader(day);
    if (full == 'Hoy' || full == 'Ayer') return full;
    return '${day.day} de ${DateHelpers.getMonthName(day.month)}';
  }

  void _scrollStripTo(int index) {
    if (!_stripController.hasClients) return;
    final target = (index * 66.0) - 120.0;
    _stripController.animateTo(
      target.clamp(0.0, _stripController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _animateTo(int target) {
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openDateJump(List<DateTime> days) async {
    HapticFeedback.selectionClick();
    final picked = await showIceBottomSheet<DateTime>(
      context,
      includeHandle: false,
      builder: (ctx) => IceDatePickerPanel(
        selectedDate: _selectedDay,
        onSelect: (date) => Navigator.of(ctx).pop(date),
        onBack: () => Navigator.of(ctx).pop(),
      ),
    );
    if (picked == null || !mounted) return;
    final normalized = DateTime(picked.year, picked.month, picked.day);
    setState(() => _selectedDay = normalized);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final merged = {...days, normalized}.toList()..sort();
      final idx = merged.indexOf(normalized);
      if (idx >= 0 && _pageController.hasClients) {
        _pageController.jumpToPage(idx);
        _scrollStripTo(idx);
      }
    });
  }
}

class _DayStrip extends StatelessWidget {
  final ScrollController controller;
  final List<DateTime> days;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _DayStrip({
    required this.controller,
    required this.days,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final day = days[index];
          final isSelected = index == selectedIndex;
          final weekday = DateHelpers.getDayName(day.weekday).substring(0, 3);
          return GestureDetector(
            onTap: () => onSelect(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: isSelected
                    ? AppColors.iceBlue.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.03),
                border: Border.all(
                  color: isSelected
                      ? AppColors.frostMist.withValues(alpha: 0.42)
                      : AppColors.frostMist.withValues(alpha: 0.07),
                  width: isSelected ? 0.9 : 0.7,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10,
                      color: isSelected
                          ? AppColors.iceBlue
                          : AppColors.iceTextMuted,
                    ),
                  ),
                  Text(
                    '${day.day}',
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextSoft,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayStatsStrip extends StatelessWidget {
  final List<TransactionEntity> items;

  const _DayStatsStrip({required this.items});

  @override
  Widget build(BuildContext context) {
    var expense = 0;
    var income = 0;
    for (final tx in items) {
      if (tx.type == TransactionType.expense) expense += tx.amountCents;
      if (tx.type == TransactionType.refund) expense -= tx.amountCents;
      if (tx.type == TransactionType.income) income += tx.amountCents;
    }
    if (expense < 0) expense = 0;
    final net = income - expense;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _StatCol(
              label: 'Gastos',
              cents: expense,
              prefix: expense > 0 ? '-' : '',
              color: expense > 0 ? AppColors.iceCoral : AppColors.iceTextSoft,
            ),
          ),
          _divider(),
          Expanded(
            child: _StatCol(
              label: 'Ingresos',
              cents: income,
              prefix: income > 0 ? '+' : '',
              color: income > 0 ? AppColors.iceEmerald : AppColors.iceTextSoft,
            ),
          ),
          _divider(),
          Expanded(
            child: _StatCol(
              label: 'Balance',
              cents: net,
              prefix: '',
              showSign: true,
              color: net >= 0 ? AppColors.iceMint : AppColors.iceCoral,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        width: 0.7,
        height: 26,
        color: AppColors.frostMist.withValues(alpha: 0.12),
      );
}

class _StatCol extends StatelessWidget {
  final String label;
  final int cents;
  final String prefix;
  final bool showSign;
  final Color color;

  const _StatCol({
    required this.label,
    required this.cents,
    required this.prefix,
    this.showSign = false,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 10.5,
            color: AppColors.iceTextMuted,
          ),
        ),
        const SizedBox(height: 2),
        MoneyText(
          cents,
          prefix: prefix,
          showSign: showSign,
          compactZeroDecimals: true,
          style: AppTypography.bodyLarge.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
