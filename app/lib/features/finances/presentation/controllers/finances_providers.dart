import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/finances_summary_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/quick_template_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../providers/finances_repository_provider.dart';

/// Seeds default categories and the unique Cash account once on startup.
final financesInitProvider = FutureProvider<void>((ref) async {
  await ref.read(financesRepositoryProvider).ensureDefaults();
});

final financeAccountsProvider = StreamProvider<List<AccountEntity>>((ref) {
  ref.watch(financesInitProvider);
  return ref.watch(financesRepositoryProvider).watchAccounts();
});

final financePocketsProvider = StreamProvider<List<PocketEntity>>((ref) {
  return ref.watch(financesRepositoryProvider).watchPockets();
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
