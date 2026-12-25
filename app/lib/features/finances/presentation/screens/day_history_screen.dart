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
import '../widgets/accounts/account_glass_surface.dart';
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
      final day = DateTime(tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day);
      grouped.putIfAbsent(day, () => []).add(tx);
    }

    // Ensure the requested initial/picked day is always present as a page.
    grouped.putIfAbsent(_selectedDay, () => const []);
    final days = grouped.keys.toList()..sort((a, b) => a.compareTo(b));
    final currentIndex = days.indexOf(_selectedDay).clamp(0, days.length - 1);

    if (!_controllerReady) {
      _pageController = PageController(initialPage: currentIndex);
      _controllerReady = true;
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
        body: PageView.builder(
          controller: _pageController,
          itemCount: days.length,
          onPageChanged: (index) {
            HapticFeedback.selectionClick();
            setState(() => _selectedDay = days[index]);
          },
          itemBuilder: (_, index) {
            final day = days[index];
            final items = grouped[day] ?? const [];
            return ListView(
              padding: EdgeInsets.fromLTRB(16, topPadding + 6, 16, 40),
              children: [
                _DaySummaryCard(
                  day: day,
                  items: items,
                  canGoPrev: index > 0,
                  canGoNext: index < days.length - 1,
                  onPrev: () => _animateTo(index - 1),
                  onNext: () => _animateTo(index + 1),
                ),
                const SizedBox(height: 18),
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
                        onTap: () =>
                            showTransactionFormSheet(context, existing: tx),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _shortTitle(DateTime day) {
    final full = DateHelpers.formatDayHeader(day);
    if (full == 'Hoy' || full == 'Ayer') return full;
    return '${day.day} de ${DateHelpers.getMonthName(day.month)}';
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
      }
    });
  }
}

class _DaySummaryCard extends StatelessWidget {
  final DateTime day;
  final List<TransactionEntity> items;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _DaySummaryCard({
    required this.day,
    required this.items,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
  });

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

    return AccountGlassSurface(
      accent: AppColors.iceBlue,
      watermarkIcon: LucideIcons.calendarDays,
      borderRadius: 22,
      gradientStrength: 0.20,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Column(
        children: [
          Row(
            children: [
              _DayArrow(
                icon: LucideIcons.chevronLeft,
                enabled: canGoPrev,
                onTap: onPrev,
              ),
              Expanded(
                child: Text(
                  DateHelpers.formatDayHeader(day),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.iceTextSoft,
                  ),
                ),
              ),
              _DayArrow(
                icon: LucideIcons.chevronRight,
                enabled: canGoNext,
                onTap: onNext,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DayStat(
                  label: 'Gastos',
                  cents: expense,
                  prefix: expense > 0 ? '-' : '',
                  color: expense > 0
                      ? AppColors.iceCoral
                      : AppColors.iceTextSoft,
                ),
              ),
              Expanded(
                child: _DayStat(
                  label: 'Ingresos',
                  cents: income,
                  prefix: income > 0 ? '+' : '',
                  color: income > 0
                      ? AppColors.iceEmerald
                      : AppColors.iceTextSoft,
                ),
              ),
              Expanded(
                child: _DayStat(
                  label: 'Balance',
                  cents: net,
                  prefix: '',
                  showSign: true,
                  color: net >= 0 ? AppColors.iceMint : AppColors.iceCoral,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayArrow extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _DayArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? AppColors.iceTextSoft
              : AppColors.iceTextMuted.withValues(alpha: 0.25),
        ),
      ),
    );
  }
}

class _DayStat extends StatelessWidget {
  final String label;
  final int cents;
  final String prefix;
  final bool showSign;
  final Color color;

  const _DayStat({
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
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
