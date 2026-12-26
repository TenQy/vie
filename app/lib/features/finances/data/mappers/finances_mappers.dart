import 'package:drift/drift.dart';
import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

extension FinanceAccountMapper on FinanceAccount {
  AccountEntity toEntity() => AccountEntity(
        id: id,
        name: name,
        type: AccountType.fromValue(type),
        parentAccountId: parentAccountId,
        balanceCents: balanceCents,
        creditLimitCents: creditLimitCents,
        statementDay: statementDay,
        paymentDueDay: paymentDueDay,
        colorHex: colorHex,
        iconKey: iconKey,
        isArchived: isArchived,
        orderIndex: orderIndex,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
      );
}

extension AccountEntityMapper on AccountEntity {
  FinanceAccountsCompanion toCompanion() => FinanceAccountsCompanion(
        id: Value(id),
        name: Value(name),
        type: Value(type.value),
        parentAccountId: Value(parentAccountId),
        balanceCents: Value(balanceCents),
        creditLimitCents: Value(creditLimitCents),
        statementDay: Value(statementDay),
        paymentDueDay: Value(paymentDueDay),
        colorHex: Value(colorHex),
        iconKey: Value(iconKey),
        isArchived: Value(isArchived),
        orderIndex: Value(orderIndex),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        syncStatus: Value(syncStatus),
      );
}

extension FinancePocketMapper on FinancePocket {
  PocketEntity toEntity() => PocketEntity(
        id: id,
        accountId: accountId,
        name: name,
        balanceCents: balanceCents,
        goalCents: goalCents,
        isCreditBacking: isCreditBacking,
        colorHex: colorHex,
        iconKey: iconKey,
        isArchived: isArchived,
        orderIndex: orderIndex,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
      );
}

extension PocketEntityMapper on PocketEntity {
  FinancePocketsCompanion toCompanion() => FinancePocketsCompanion(
        id: Value(id),
        accountId: Value(accountId),
        name: Value(name),
        balanceCents: Value(balanceCents),
        goalCents: Value(goalCents),
        isCreditBacking: Value(isCreditBacking),
        colorHex: Value(colorHex),
        iconKey: Value(iconKey),
        isArchived: Value(isArchived),
        orderIndex: Value(orderIndex),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        syncStatus: Value(syncStatus),
      );
}

extension FinanceCategoryMapper on FinanceCategory {
  CategoryEntity toEntity() => CategoryEntity(
        id: id,
        name: name,
        type: CategoryType.fromValue(type),
        iconKey: iconKey,
        colorHex: colorHex,
        isSystem: isSystem,
        orderIndex: orderIndex,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
      );
}

extension CategoryEntityMapper on CategoryEntity {
  FinanceCategoriesCompanion toCompanion() => FinanceCategoriesCompanion(
        id: Value(id),
        name: Value(name),
        type: Value(type.value),
        iconKey: Value(iconKey),
        colorHex: Value(colorHex),
        isSystem: Value(isSystem),
        orderIndex: Value(orderIndex),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        syncStatus: Value(syncStatus),
      );
}

extension FinanceTransactionMapper on FinanceTransaction {
  TransactionEntity toEntity() => TransactionEntity(
        id: id,
        type: TransactionType.fromValue(type),
        amountCents: amountCents,
        title: title,
        notes: notes,
        sourceAccountId: sourceAccountId,
        sourcePocketId: sourcePocketId,
        destinationAccountId: destinationAccountId,
        destinationPocketId: destinationPocketId,
        categoryId: categoryId,
        occurredAt: occurredAt,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
      );
}

extension TransactionEntityMapper on TransactionEntity {
  FinanceTransactionsCompanion toCompanion() => FinanceTransactionsCompanion(
        id: Value(id),
        type: Value(type.value),
        amountCents: Value(amountCents),
        title: Value(title),
        notes: Value(notes),
        sourceAccountId: Value(sourceAccountId),
        sourcePocketId: Value(sourcePocketId),
        destinationAccountId: Value(destinationAccountId),
        destinationPocketId: Value(destinationPocketId),
        categoryId: Value(categoryId),
        occurredAt: Value(occurredAt),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        syncStatus: Value(syncStatus),
      );
}

extension FinanceQuickTemplateMapper on FinanceQuickTemplate {
  QuickTemplateEntity toEntity() => QuickTemplateEntity(
        id: id,
        title: title,
        type: TransactionType.fromValue(type),
        amountCents: amountCents,
        sourceAccountId: sourceAccountId,
        sourcePocketId: sourcePocketId,
        destinationAccountId: destinationAccountId,
        destinationPocketId: destinationPocketId,
        categoryId: categoryId,
        iconKey: iconKey,
        orderIndex: orderIndex,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
      );
}

extension QuickTemplateEntityMapper on QuickTemplateEntity {
  FinanceQuickTemplatesCompanion toCompanion() =>
      FinanceQuickTemplatesCompanion(
        id: Value(id),
        title: Value(title),
        type: Value(type.value),
        amountCents: Value(amountCents),
        sourceAccountId: Value(sourceAccountId),
        sourcePocketId: Value(sourcePocketId),
        destinationAccountId: Value(destinationAccountId),
        destinationPocketId: Value(destinationPocketId),
        categoryId: Value(categoryId),
        iconKey: Value(iconKey),
        orderIndex: Value(orderIndex),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        syncStatus: Value(syncStatus),
      );
}

extension FinanceRecurringRuleMapper on FinanceRecurringRule {
  RecurringRuleEntity toEntity() => RecurringRuleEntity(
        id: id,
        title: title,
        type: TransactionType.fromValue(type),
        amountCents: amountCents,
        frequency: RecurringFrequency.fromValue(frequency),
        anchorDay: anchorDay,
        sourceAccountId: sourceAccountId,
        sourcePocketId: sourcePocketId,
        destinationAccountId: destinationAccountId,
        destinationPocketId: destinationPocketId,
        categoryId: categoryId,
        nextDueDate: nextDueDate,
        endDate: endDate,
        autoRegister: autoRegister,
        isActive: isActive,
        lastExecutedAt: lastExecutedAt,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: syncStatus,
      );
}

extension RecurringRuleEntityMapper on RecurringRuleEntity {
  FinanceRecurringRulesCompanion toCompanion() =>
      FinanceRecurringRulesCompanion(
        id: Value(id),
        title: Value(title),
        type: Value(type.value),
        amountCents: Value(amountCents),
        frequency: Value(frequency.value),
        anchorDay: Value(anchorDay),
        sourceAccountId: Value(sourceAccountId),
        sourcePocketId: Value(sourcePocketId),
        destinationAccountId: Value(destinationAccountId),
        destinationPocketId: Value(destinationPocketId),
        categoryId: Value(categoryId),
        nextDueDate: Value(nextDueDate),
        endDate: Value(endDate),
        autoRegister: Value(autoRegister),
        isActive: Value(isActive),
        lastExecutedAt: Value(lastExecutedAt),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        syncStatus: Value(syncStatus),
      );
}
