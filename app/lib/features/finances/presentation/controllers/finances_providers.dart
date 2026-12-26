import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/finances_summary_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';

/// Seeds defaults and runs any due auto-register recurring rules on startup.
final financesInitProvider = FutureProvider<void>((ref) async {
  final repo = ref.read(financesRepositoryProvider);
  await repo.ensureDefaults();
  await repo.processDueAutoRecurring();
});

final financeAccountsProvider = StreamProvider<List<AccountEntity>>((ref) {
  ref.watch(financesInitProvider);
  return ref.watch(financesRepositoryProvider).watchAccounts();
});

final financePocketsProvider = StreamProvider<List<PocketEntity>>((ref) {
  return ref.watch(financesRepositoryProvider).watchPockets();
});

final archivedAccountsProvider = StreamProvider<List<AccountEntity>>((ref) {
  return ref
      .watch(financesRepositoryProvider)
      .watchAccounts(includeArchived: true)
      .map((list) => list.where((a) => a.isArchived).toList());
});

final archivedPocketsProvider = StreamProvider<List<PocketEntity>>((ref) {
  return ref
      .watch(financesRepositoryProvider)
      .watchPockets(includeArchived: true)
      .map((list) => list.where((p) => p.isArchived).toList());
});

final allAccountsIncludingArchivedProvider =
    StreamProvider<List<AccountEntity>>((ref) {
  return ref
      .watch(financesRepositoryProvider)
      .watchAccounts(includeArchived: true);
});

final financeCategoriesProvider = StreamProvider<List<CategoryEntity>>((ref) {
  ref.watch(financesInitProvider);
  return ref.watch(financesRepositoryProvider).watchCategories();
});

final financeTransactionsProvider =
    StreamProvider<List<TransactionEntity>>((ref) {
  return ref.watch(financesRepositoryProvider).watchTransactions();
});

final financeQuickTemplatesProvider =
    StreamProvider<List<QuickTemplateEntity>>((ref) {
  return ref.watch(financesRepositoryProvider).watchQuickTemplates();
});

final financeRecurringRulesProvider =
    StreamProvider<List<RecurringRuleEntity>>((ref) {
  ref.watch(financesInitProvider);
  return ref.watch(financesRepositoryProvider).watchRecurringRules();
});

/// Global privacy toggle hiding all [MoneyText] figures across the app.
final privacyModeProvider = StateProvider<bool>((ref) => false);

final selectedFinanceMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

/// Holds up to 2 most recently picked account/pocket colors for quick reuse.
final recentFinanceColorsProvider = StateProvider<List<String>>((ref) => const []);

/// Pushes [hex] to the front of [recentFinanceColorsProvider], keeping at most 2.
void pushRecentFinanceColor(WidgetRef ref, String hex) {
  final current = ref.read(recentFinanceColorsProvider);
  ref.read(recentFinanceColorsProvider.notifier).state = [
    hex,
    ...current.where((c) => c.toUpperCase() != hex.toUpperCase()),
  ].take(2).toList();
}

final financesSummaryProvider = Provider<FinancesSummaryEntity>((ref) {
  final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
  final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
  final transactions =
      ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
  final month = ref.watch(selectedFinanceMonthProvider);

  return FinancesSummaryEntity.compute(
    accounts: accounts,
    pockets: pockets,
    transactions: transactions,
    month: month,
  );
});
