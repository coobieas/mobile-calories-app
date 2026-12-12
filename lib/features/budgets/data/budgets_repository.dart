import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final budgetsRepositoryProvider = Provider<BudgetsRepository>(
  (ref) => BudgetsRepository(ref.watch(appDatabaseProvider)),
);

class BudgetsRepository {
  new(this._db);

  final AppDatabase _db;

  Stream<List<BudgetRow>> watchAll() {
    return (_db.select(_db.budgets)
          ..where((b) => b.deletedAt.isNull())
          ..orderBy([(b) => OrderingTerm.asc(b.createdAt)]))
        .watch();
  }

  /// Creates a monthly budget. `categoryId == null` limits all expenses.
  Future<String> create({required Money limit, String? categoryId}) async {
    _checkPositive(limit);
    final row = await _db
        .into(_db.budgets)
        .insertReturning(
          BudgetsCompanion.insert(
            categoryId: Value(categoryId),
            amountMinor: limit.minor,
            currency: limit.currency.code,
            period: BudgetPeriod.month,
            startDate: DateRange.month(DateTime.now()).startUtc,
          ),
        );
    return row.id;
  }

  Future<void> edit(String id, {required Money limit, String? categoryId}) {
    _checkPositive(limit);
    return (_db.update(_db.budgets)..where((b) => b.id.equals(id))).write(
      BudgetsCompanion(
        categoryId: Value(categoryId),
        amountMinor: Value(limit.minor),
        currency: Value(limit.currency.code),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  Future<void> delete(String id) {
    final now = nowUtc();
    return (_db.update(_db.budgets)..where((b) => b.id.equals(id))).write(
      BudgetsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  void _checkPositive(Money limit) {
    if (limit.minor <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive');
    }
  }
}
