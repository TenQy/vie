import 'package:drift/drift.dart';

class FinanceAccounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  /// Account kind: 'cash', 'institution', 'debit', 'prepaid', 'credit'.
  TextColumn get type => text()();
  /// For non-credit accounts: available liquid balance (excluding pockets).
  /// For credit accounts: current used amount / debt owed.
  IntColumn get balanceCents => integer().withDefault(const Constant(0))();
  /// Optional parent bank account id (used to group cards under a bank).
  TextColumn get parentAccountId => text().nullable()();
  /// Credit limit in cents (only meaningful when type == 'credit').
  IntColumn get creditLimitCents => integer().nullable()();
  /// Optional billing statement cut-off day (1..31) for credit cards.
  IntColumn get statementDay => integer().nullable()();
  /// Optional payment due day (1..31) for credit cards.
  IntColumn get paymentDueDay => integer().nullable()();
  TextColumn get colorHex => text().withDefault(const Constant('38BDF8'))();
  TextColumn get iconKey => text().withDefault(const Constant('wallet'))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

class FinancePockets extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(FinanceAccounts, #id)();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get balanceCents => integer().withDefault(const Constant(0))();
  IntColumn get goalCents => integer().nullable()();
  /// Whether this pocket is reserved to back credit card debt.
  BoolColumn get isCreditBacking =>
      boolean().withDefault(const Constant(false))();
  TextColumn get colorHex => text().withDefault(const Constant('8ED4B8'))();
  TextColumn get iconKey =>
      text().withDefault(const Constant('piggy_bank'))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

class FinanceCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  /// Category kind: 'expense' or 'income'.
  TextColumn get type => text()();
  TextColumn get iconKey => text().withDefault(const Constant('tag'))();
  TextColumn get colorHex => text().withDefault(const Constant('38BDF8'))();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

class FinanceTransactions extends Table {
  TextColumn get id => text()();
  /// Type: 'expense', 'income', 'transfer', 'credit_payment', 'refund', 'adjustment'.
  TextColumn get type => text()();
  IntColumn get amountCents => integer()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  TextColumn get notes => text().nullable()();
  TextColumn get sourceAccountId =>
      text().nullable().references(FinanceAccounts, #id)();
  TextColumn get sourcePocketId =>
      text().nullable().references(FinancePockets, #id)();
  TextColumn get destinationAccountId =>
      text().nullable().references(FinanceAccounts, #id)();
  TextColumn get destinationPocketId =>
      text().nullable().references(FinancePockets, #id)();
  TextColumn get categoryId =>
      text().nullable().references(FinanceCategories, #id)();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

class FinanceQuickTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 60)();
  /// Type: 'expense', 'income', 'transfer', 'credit_payment', 'refund'.
  TextColumn get type => text()();
  IntColumn get amountCents => integer()();
  TextColumn get sourceAccountId =>
      text().nullable().references(FinanceAccounts, #id)();
  TextColumn get sourcePocketId =>
      text().nullable().references(FinancePockets, #id)();
  TextColumn get destinationAccountId =>
      text().nullable().references(FinanceAccounts, #id)();
  TextColumn get destinationPocketId =>
      text().nullable().references(FinancePockets, #id)();
  TextColumn get categoryId =>
      text().nullable().references(FinanceCategories, #id)();
  TextColumn get iconKey => text().withDefault(const Constant('zap'))();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

class FinanceRecurringRules extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 80)();
  /// Type: 'expense' (subscription/fixed bill) or 'income' (salary/fixed income).
  TextColumn get type => text()();
  IntColumn get amountCents => integer()();
  /// Frequency: 'weekly', 'biweekly', 'semimonthly', 'monthly', 'yearly'.
  TextColumn get frequency => text()();
  /// Anchor day: weekday (1..7) for weekly, or day-of-month (1..31) for monthly/yearly.
  IntColumn get anchorDay => integer().nullable()();
  TextColumn get sourceAccountId =>
      text().nullable().references(FinanceAccounts, #id)();
  TextColumn get sourcePocketId =>
      text().nullable().references(FinancePockets, #id)();
  TextColumn get destinationAccountId =>
      text().nullable().references(FinanceAccounts, #id)();
  TextColumn get destinationPocketId =>
      text().nullable().references(FinancePockets, #id)();
  TextColumn get categoryId =>
      text().nullable().references(FinanceCategories, #id)();
  DateTimeColumn get nextDueDate => dateTime()();
  /// Optional end date for finite plans (e.g. student discount or non-renewing annual plan).
  DateTimeColumn get endDate => dateTime().nullable()();
  BoolColumn get autoRegister => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastExecutedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}
