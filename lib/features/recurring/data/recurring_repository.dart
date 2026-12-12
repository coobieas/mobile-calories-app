import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/recurring/domain/schedule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final recurringRepositoryProvider = Provider<RecurringRepository>(
  (ref) => RecurringRepository(ref.watch(appDatabaseProvider)),
);

/// Active recurring rules, oldest first.
final recurringRulesProvider = StreamProvider<List<RecurringRuleRow>>(
  (ref) => ref.watch(recurringRepositoryProvider).watchAll(),
);

/// Active rules with the date of their next operation (`null` once ended),
/// soonest first. Updates when rules or operations change.
final upcomingRecurringProvider = StreamProvider<List<UpcomingPayment>>(
  (ref) => ref.watch(recurringRepositoryProvider).watchUpcoming(),
);

/// A rule and the day its next operation will be recorded.
typedef UpcomingPayment = ({RecurringRuleRow rule, DateTime? next});

/// Local noon of [day]: far enough from midnight that the stored UTC instant
/// maps back to the same calendar day after a time-zone change.
DateTime _noon(DateTime day) => DateTime(day.year, day.month, day.day, 12);

/// The schedule of a stored [rule].
Schedule scheduleOf(RecurringRuleRow rule) => Schedule(
  start: rule.startDate.toLocal(),
  frequency: rule.frequency,
  interval: rule.interval,
  end: rule.endDate?.toLocal(),
);

/// Templates for regular payments and income (rent, subscriptions, salary).
///
/// Due operations are written as ordinary transactions linked by
/// `recurring_rule_id` when the app starts ([createDue]); editing a rule
/// changes only future operations.
class RecurringRepository {
  new(this._db);

  final AppDatabase _db;

  Stream<List<RecurringRuleRow>> watchAll() {
    return (_db.select(_db.recurringRules)
          ..where((r) => r.deletedAt.isNull())
          ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
        .watch();
  }

  Stream<List<UpcomingPayment>> watchUpcoming() {
    // One query over rules and operations: it re-runs when either changes,
    // because creating an operation moves a rule's next date.
    return _db
        .customSelect(
          '''
SELECT r.*,
       (SELECT MAX(t.occurred_at) FROM transactions t
        WHERE t.recurring_rule_id = r.id) AS last_created
FROM recurring_rules r
WHERE r.deleted_at IS NULL
ORDER BY r.created_at
''',
          readsFrom: {_db.recurringRules, _db.transactions},
        )
        .watch()
        .map((rows) {
          final result = [
            for (final row in rows)
              () {
                final rule = _db.recurringRules.map(row.data);
                return (
                  rule: rule,
                  next: _next(rule, row.readNullable<DateTime>('last_created')),
                );
              }(),
          ];
          final far = DateTime(9999);
          return result
            ..sort((a, b) => (a.next ?? far).compareTo(b.next ?? far));
        });
  }

  Future<String> create({
    required TransactionType type,
    required String accountId,
    required Money amount,
    required DateTime start,
    required RecurrenceFrequency frequency,
    int interval = 1,
    String? categoryId,
    String? note,
  }) async {
    _check(amount, interval);
    final row = await _db
        .into(_db.recurringRules)
        .insertReturning(
          RecurringRulesCompanion.insert(
            type: type,
            accountId: accountId,
            categoryId: Value(categoryId),
            amountMinor: amount.minor,
            currency: amount.currency.code,
            note: Value(_clean(note)),
            frequency: frequency,
            interval: Value(interval),
            startDate: _noon(start).toUtc(),
            mode: RecurrenceMode.auto,
          ),
        );
    return row.id;
  }

  /// Changes a rule. Operations already created stay as they are.
  Future<void> edit(
    String id, {
    required TransactionType type,
    required String accountId,
    required Money amount,
    required DateTime start,
    required RecurrenceFrequency frequency,
    int interval = 1,
    String? categoryId,
    String? note,
  }) {
    _check(amount, interval);
    return (_db.update(
      _db.recurringRules,
    )..where((r) => r.id.equals(id))).write(
      RecurringRulesCompanion(
        type: Value(type),
        accountId: Value(accountId),
        categoryId: Value(categoryId),
        amountMinor: Value(amount.minor),
        currency: Value(amount.currency.code),
        note: Value(_clean(note)),
        frequency: Value(frequency),
        interval: Value(interval),
        startDate: Value(_noon(start).toUtc()),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  /// Stops a rule. Operations it already created are kept.
  Future<void> delete(String id) {
    final now = nowUtc();
    return (_db.update(
      _db.recurringRules,
    )..where((r) => r.id.equals(id))).write(
      RecurringRulesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  /// Writes every operation that is due by [now] and not created yet, and
  /// returns how many were created.
  ///
  /// The newest operation a rule created, deleted ones included, marks where
  /// it left off, so a deleted operation is not created again and running
  /// this twice creates nothing new.
  Future<int> createDue(DateTime now) {
    return _db.transaction(() async {
      final rules =
          await (_db.select(_db.recurringRules).join([
                innerJoin(
                  _db.accounts,
                  _db.accounts.id.equalsExp(_db.recurringRules.accountId),
                ),
              ])..where(
                _db.recurringRules.deletedAt.isNull() &
                    _db.accounts.deletedAt.isNull() &
                    // Keep amounts in the account's currency.
                    _db.accounts.currency.equalsExp(
                      _db.recurringRules.currency,
                    ),
              ))
              .map((r) => r.readTable(_db.recurringRules))
              .get();
      var created = 0;
      for (final rule in rules) {
        final last = await _lastCreated(rule.id);
        final dates = scheduleOf(rule)
            .between(after: last?.toLocal(), until: now);
        for (final date in dates) {
          await _db
              .into(_db.transactions)
              .insert(
                TransactionsCompanion.insert(
                  type: rule.type,
                  accountId: rule.accountId,
                  categoryId: Value(rule.categoryId),
                  amountMinor: rule.amountMinor,
                  currency: rule.currency,
                  occurredAt: _noon(date).toUtc(),
                  note: Value(rule.note),
                  recurringRuleId: Value(rule.id),
                ),
              );
          created++;
        }
      }
      return created;
    });
  }

  /// Date the next operation of [rule] will be created on, or `null` when the
  /// rule has ended.
  Future<DateTime?> nextDate(RecurringRuleRow rule) async =>
      _next(rule, await _lastCreated(rule.id));

  /// When [ruleId] last created an operation (deleted ones included), as a
  /// local time; `null` if never.
  Future<DateTime?> lastCreated(String ruleId) async =>
      (await _lastCreated(ruleId))?.toLocal();

  static DateTime? _next(RecurringRuleRow rule, DateTime? lastCreated) =>
      nextOccurrence(scheduleOf(rule), lastCreated);

  /// The first date of [schedule] after [lastCreated], or its start.
  static DateTime? nextOccurrence(Schedule schedule, DateTime? lastCreated) {
    return schedule.nextAfter(
      lastCreated?.toLocal() ??
          schedule.occurrence(0).subtract(const Duration(days: 1)),
    );
  }

  Future<DateTime?> _lastCreated(String ruleId) {
    final latest = _db.transactions.occurredAt.max();
    return (_db.selectOnly(_db.transactions)
          ..addColumns([latest])
          ..where(_db.transactions.recurringRuleId.equals(ruleId)))
        .map((r) => r.read(latest))
        .getSingle();
  }

  static void _check(Money amount, int interval) {
    if (amount.minor <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive');
    }
    if (interval <= 0) {
      throw ArgumentError.value(interval, 'interval', 'Must be positive');
    }
  }

  static String? _clean(String? note) {
    final t = note?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}
