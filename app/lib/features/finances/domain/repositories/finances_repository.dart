import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/finances_backup_summary.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

/// Thrown when an operation references an account or pocket that no longer exists
/// or has been archived.
class ArchivedEndpointException implements Exception {
  final String message;
  const ArchivedEndpointException([
    this.message = 'La cuenta o apartado seleccionado fue archivado.',
  ]);

  @override
  String toString() => message;
}

abstract class FinancesRepository {
  // Seeding (default categories and unique default Cash account)
  Future<void> ensureDefaults();

  // Streams
  Stream<List<AccountEntity>> watchAccounts({bool includeArchived = false});
  Stream<List<PocketEntity>> watchPockets({bool includeArchived = false});
  Stream<List<CategoryEntity>> watchCategories();
  Stream<List<TransactionEntity>> watchTransactions();
  Stream<List<QuickTemplateEntity>> watchQuickTemplates();
  Stream<List<RecurringRuleEntity>> watchRecurringRules();

  // Accounts
  Future<void> saveAccount(AccountEntity account);
  Future<void> archiveAccount(String accountId);
  Future<void> restoreAccount(String accountId);

  // Pockets
  Future<void> savePocket(PocketEntity pocket);
  Future<void> archivePocket(String pocketId);
  Future<void> restorePocket(String pocketId);

  // Categories
  Future<void> saveCategory(CategoryEntity category);
  Future<void> deleteCategory(String categoryId);

  // Transactions (atomic balance updates)
  Future<void> recordTransaction(TransactionEntity transaction);
  Future<void> updateTransaction(TransactionEntity transaction);
  Future<void> deleteTransaction(String transactionId);

  /// Records an adjustment transaction so that the target reaches [targetBalanceCents].
  Future<void> adjustAccountBalance({
    required String accountId,
    required int targetBalanceCents,
    String? notes,
  });

  /// Records an adjustment transaction so that the pocket reaches [targetBalanceCents].
  Future<void> adjustPocketBalance({
    required String pocketId,
    required int targetBalanceCents,
    String? notes,
  });

  // Quick templates
  Future<void> saveQuickTemplate(QuickTemplateEntity template);
  Future<void> deleteQuickTemplate(String templateId);
  /// Records a transaction from [template] and returns the created transaction ID.
  Future<String> executeQuickTemplate(QuickTemplateEntity template);

  // Recurring rules (subscriptions, fixed bills, salary)
  Future<void> saveRecurringRule(RecurringRuleEntity rule);
  Future<void> deleteRecurringRule(String ruleId);
  /// Records one real transaction snapshot on [occurredAt] and advances the
  /// rule's nextDueDate without mutating past history.
  Future<void> executeRecurringRule(
    RecurringRuleEntity rule, {
    DateTime? occurredAt,
  });
  /// Advances a rule's nextDueDate to the next cycle without recording a transaction.
  Future<void> skipRecurringRule(RecurringRuleEntity rule);
  /// Auto-registers all active `autoRegister` rules whose due date <= [now].
  Future<int> processDueAutoRecurring({DateTime? now});

  // Local JSON backup (Finances module only)
  Future<String> exportBackupJson();
  FinancesBackupSummary parseBackupSummary(String jsonContent);
  Future<FinancesBackupSummary> importBackupJson(String jsonContent);
}
