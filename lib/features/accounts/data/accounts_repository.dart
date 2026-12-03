import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/accounts/domain/account_with_balance.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accountsRepositoryProvider = Provider<AccountsRepository>(
  (ref) => AccountsRepository(ref.watch(appDatabaseProvider)),
);

class AccountsRepository {
  new(this._db);

  final AppDatabase _db;

  /// Creates an account and returns its id.
  Future<String> create({
    required String name,
    required AccountType type,
    required Money initialBalance,
    int? color,
    String? icon,
  }) async {
    final row = await _db
        .into(_db.accounts)
        .insertReturning(
          AccountsCompanion.insert(
            name: name.trim(),
            type: type,
            currency: initialBalance.currency.code,
            initialBalanceMinor: Value(initialBalance.minor),
            color: Value(color),
            icon: Value(icon),
          ),
        );
    return row.id;
  }

  Future<void> rename(String id, String name) {
    return (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
      AccountsCompanion(
        name: Value(name.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Soft-deletes the account. Its operations stay for history and sync.
  Future<void> delete(String id) {
    final now = DateTime.now();
    return (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
      AccountsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  Future<AccountRow?> findById(String id) {
    return (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deletedAt.isNull())).getSingleOrNull();
  }

  /// Live list of active accounts with computed balances.
  Stream<List<AccountWithBalance>> watchAllWithBalance() {
    return _db
        .customSelect(
          '''
SELECT a.*,
       a.initial_balance_minor + COALESCE(SUM(
         CASE t.type WHEN 'income' THEN t.amount_minor ELSE -t.amount_minor END
       ), 0) AS balance_minor
FROM accounts a
LEFT JOIN transactions t
  ON t.account_id = a.id AND t.deleted_at IS NULL
WHERE a.deleted_at IS NULL AND a.is_archived = 0
GROUP BY a.id
ORDER BY a.sort_order, a.created_at
''',
          readsFrom: {_db.accounts, _db.transactions},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              AccountWithBalance(
                _db.accounts.map(row.data),
                row.read<int>('balance_minor'),
              ),
          ],
        );
  }
}
