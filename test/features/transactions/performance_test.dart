import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

/// Several years of heavy use: 30 000 operations, every tenth a transfer.
void main() {
  late AppDatabase db;
  late TransactionsRepository tx;
  late AccountsRepository accounts;
  final start = DateTime(2023);

  setUpAll(() async {
    db = createTestDatabase();
    tx = TransactionsRepository(db);
    accounts = AccountsRepository(db);
    final a = await accounts.create(
      name: 'A',
      type: AccountType.card,
      initialBalance: const Money(0, Currency.uah),
    );
    final b = await accounts.create(
      name: 'B',
      type: AccountType.cash,
      initialBalance: const Money(0, Currency.uah),
    );
    await db.batch((batch) {
      for (var i = 0; i < 30000; i++) {
        final at = start.add(Duration(hours: i)).toUtc();
        final group = i % 10 == 0 ? newId() : null;
        batch.insert(
          db.transactions,
          TransactionsCompanion.insert(
            type: TransactionType.expense,
            accountId: a,
            amountMinor: 100 + i % 900,
            currency: 'UAH',
            occurredAt: at,
            categoryId: Value(stableId('category:food')),
            transferGroupId: Value(group),
          ),
        );
        if (group != null) {
          batch.insert(
            db.transactions,
            TransactionsCompanion.insert(
              type: TransactionType.income,
              accountId: b,
              amountMinor: 100 + i % 900,
              currency: 'UAH',
              occurredAt: at,
              transferGroupId: Value(group),
            ),
          );
        }
      }
    });
  });
  tearDownAll(() => db.close());

  Future<String> plan(String sql, [List<Object> args = const []]) async {
    final rows = await db
        .customSelect(
          'EXPLAIN QUERY PLAN $sql',
          variables: [for (final a in args) Variable(a)],
        )
        .get();
    return rows.map((r) => r.read<String>('detail')).join('\n');
  }

  test('month and transfer lookups use indexes', () async {
    final byDate = await plan(
      'SELECT * FROM transactions WHERE occurred_at >= ? AND occurred_at < ?',
      ['2024-01-01', '2024-02-01'],
    );
    expect(byDate, contains('idx_transactions_date'));
    final legs = await plan(
      'SELECT * FROM transactions WHERE transfer_group_id = ?',
      ['x'],
    );
    expect(legs, contains('idx_transactions_transfer'));
  });

  test('a month list and balances stay fast', () async {
    final month = DateRange.month(DateTime(2024, 6, 15));
    final sw = Stopwatch()..start();
    final items = await tx.watchDetails(range: month).first;
    final listMs = sw.elapsedMilliseconds;
    sw.reset();
    final balances = await accounts.watchAllWithBalance().first;
    final balanceMs = sw.elapsedMilliseconds;

    expect(items.length, greaterThan(600));
    expect(
      items
          .where((i) => i.isTransfer)
          .every((i) => i.counterpartAccountName == 'B'),
      isTrue,
    );
    expect(balances, hasLength(2));
    // Generous bounds for slow CI machines; locally both take a few ms.
    expect(listMs, lessThan(1500), reason: 'month list took $listMs ms');
    expect(balanceMs, lessThan(1500), reason: 'balances took $balanceMs ms');
  });
}
