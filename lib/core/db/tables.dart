import 'package:drift/drift.dart';
import 'package:finance_app/core/utils/ids.dart';

// Drift column checks reference the column's own getter by design.
// ignore_for_file: recursive_getters

/// User id used before the person signs in (stage 2 replaces it with the
/// Supabase user id on first login).
const localUserId = 'local';

/// Current time in UTC. All instants are stored in UTC so that ISO text
/// values compare correctly in SQL; convert with `toLocal()` for display.
DateTime nowUtc() => DateTime.now().toUtc();

/// Columns every synced table has: client-side UUID, owner, timestamps and
/// soft delete. Deletions only set [deletedAt] so they can reach other devices.
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get userId =>
      text().named('user_id').withDefault(const Constant(localUserId))();
  DateTimeColumn get createdAt =>
      dateTime().named('created_at').clientDefault(nowUtc)();
  DateTimeColumn get updatedAt =>
      dateTime().named('updated_at').clientDefault(nowUtc)();
  DateTimeColumn get deletedAt => dateTime().named('deleted_at').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

enum AccountType { cash, card, bank, savings }

enum CategoryKind { income, expense }

/// Direction of money for a single row in `transactions`.
///
/// A transfer is two rows sharing `transfer_group_id`: an `expense` on the
/// source account and an `income` on the destination account. Reports exclude
/// rows with a transfer group, balances include them.
enum TransactionType { income, expense }

enum BudgetPeriod { month }

enum RateSource { manual, api }

enum RecurrenceFrequency { day, week, month, year }

enum RecurrenceMode { auto, confirm }

@DataClassName('AccountRow')
class Accounts extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get type => textEnum<AccountType>()();

  /// ISO 4217 code.
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  IntColumn get initialBalanceMinor =>
      integer().named('initial_balance_minor').withDefault(const Constant(0))();
  IntColumn get color => integer().nullable()();
  TextColumn get icon => text().nullable()();
  BoolColumn get isArchived =>
      boolean().named('is_archived').withDefault(const Constant(false))();
  IntColumn get sortOrder =>
      integer().named('sort_order').withDefault(const Constant(0))();
}

@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get parentId =>
      text().named('parent_id').nullable().references(Categories, #id)();
  IntColumn get color => integer().nullable()();
  TextColumn get icon => text().nullable()();
  BoolColumn get isArchived =>
      boolean().named('is_archived').withDefault(const Constant(false))();
  IntColumn get sortOrder =>
      integer().named('sort_order').withDefault(const Constant(0))();
}

@DataClassName('TransactionRow')
@TableIndex(name: 'idx_transactions_user_date', columns: {#userId, #occurredAt})
@TableIndex(name: 'idx_transactions_account', columns: {#accountId})
@TableIndex(name: 'idx_transactions_category', columns: {#categoryId})
// Month lists and reports filter by date only.
@TableIndex(name: 'idx_transactions_date', columns: {#occurredAt})
// Pairs the two legs of a transfer in list queries.
@TableIndex(name: 'idx_transactions_transfer', columns: {#transferGroupId})
class Transactions extends Table with SyncColumns {
  TextColumn get type => textEnum<TransactionType>()();
  TextColumn get accountId =>
      text().named('account_id').references(Accounts, #id)();
  TextColumn get categoryId =>
      text().named('category_id').nullable().references(Categories, #id)();

  /// Always positive; the sign comes from [type].
  IntColumn get amountMinor =>
      integer().named('amount_minor').check(amountMinor.isBiggerThanValue(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get occurredAt => dateTime().named('occurred_at')();
  TextColumn get note => text().nullable()();
  TextColumn get transferGroupId =>
      text().named('transfer_group_id').nullable()();
  TextColumn get recurringRuleId => text()
      .named('recurring_rule_id')
      .nullable()
      .references(RecurringRules, #id)();
}

@DataClassName('BudgetRow')
class Budgets extends Table with SyncColumns {
  /// `null` means a budget for all expenses.
  TextColumn get categoryId =>
      text().named('category_id').nullable().references(Categories, #id)();
  IntColumn get amountMinor =>
      integer().named('amount_minor').check(amountMinor.isBiggerThanValue(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  TextColumn get period => textEnum<BudgetPeriod>()();
  DateTimeColumn get startDate => dateTime().named('start_date')();
}

@DataClassName('ExchangeRateRow')
class ExchangeRates extends Table with SyncColumns {
  TextColumn get base => text().withLength(min: 3, max: 3)();
  TextColumn get quote => text().withLength(min: 3, max: 3)();

  /// Decimal as a string (e.g. `41.5023`), never a double.
  TextColumn get rate => text()();

  /// Day the rate applies to (local midnight).
  DateTimeColumn get date => dateTime()();
  TextColumn get source => textEnum<RateSource>()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {userId, base, quote, date, source},
  ];
}

/// One row per user.
@DataClassName('SettingsRow')
class Settings extends Table with SyncColumns {
  TextColumn get baseCurrency => text()
      .named('base_currency')
      .withLength(min: 3, max: 3)
      .withDefault(const Constant('UAH'))();

  /// `null` follows the device language.
  TextColumn get locale => text().nullable()();

  /// 1 = Monday … 7 = Sunday (ISO 8601).
  IntColumn get firstDayOfWeek =>
      integer().named('first_day_of_week').withDefault(const Constant(1))();

  /// App lock with biometrics or the device passcode.
  BoolColumn get pinEnabled =>
      boolean().named('pin_enabled').withDefault(const Constant(false))();

  /// How long the app may stay in the background before it locks again.
  IntColumn get lockTimeoutSeconds =>
      integer().named('lock_timeout_seconds').withDefault(const Constant(60))();
  DateTimeColumn get lastBackupAt =>
      dateTime().named('last_backup_at').nullable()();
  DateTimeColumn get ratesUpdatedAt =>
      dateTime().named('rates_updated_at').nullable()();
}

/// Templates for recurring operations (UI arrives in stage 3; the table and
/// `transactions.recurring_rule_id` exist now to avoid a data migration).
@DataClassName('RecurringRuleRow')
class RecurringRules extends Table with SyncColumns {
  TextColumn get type => textEnum<TransactionType>()();
  TextColumn get accountId =>
      text().named('account_id').references(Accounts, #id)();
  TextColumn get categoryId =>
      text().named('category_id').nullable().references(Categories, #id)();
  IntColumn get amountMinor =>
      integer().named('amount_minor').check(amountMinor.isBiggerThanValue(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  TextColumn get note => text().nullable()();
  TextColumn get frequency => textEnum<RecurrenceFrequency>()();
  IntColumn get interval => integer().withDefault(const Constant(1))();
  IntColumn get dayOfMonth => integer().named('day_of_month').nullable()();
  IntColumn get weekday => integer().nullable()();
  DateTimeColumn get startDate => dateTime().named('start_date')();
  DateTimeColumn get endDate => dateTime().named('end_date').nullable()();
  TextColumn get mode => textEnum<RecurrenceMode>()();
}
