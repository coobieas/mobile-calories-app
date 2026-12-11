import 'package:drift/drift.dart' show OrderingTerm;
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/recurring/data/recurring_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late RecurringRepository repo;
  late String card;

  setUp(() async {
    db = createTestDatabase();
    repo = RecurringRepository(db);
    card = await AccountsRepository(db).create(
      name: 'Card',
      type: AccountType.card,
      initialBalance: const Money(0, Currency.uah),
    );
  });
  tearDown(() => db.close());

  Future<List<TransactionRow>> created() =>
      (db.select(db.transactions)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
          .get();

  Future<String> rent({DateTime? start}) => repo.create(
    type: TransactionType.expense,
    accountId: card,
    amount: const Money(1200000, Currency.uah),
    start: start ?? DateTime(2026, 10, 31),
    frequency: RecurrenceFrequency.month,
    note: ' Rent ',
  );

  test('creates missed operations once, at local noon', () async {
    final id = await rent();
    expect(await repo.createDue(DateTime(2026, 12, 15)), 2); // Oct 31, Nov 30
    expect(await repo.createDue(DateTime(2026, 12, 15)), 0);

    final rows = await created();
    expect(rows.map((t) => t.occurredAt.toLocal()), [
      DateTime(2026, 10, 31, 12),
      DateTime(2026, 11, 30, 12),
    ]);
    expect(rows.first.recurringRuleId, id);
    expect(rows.first.note, 'Rent');
    expect(rows.first.amountMinor, 1200000);

    expect(await repo.createDue(DateTime(2026, 12, 31, 8)), 1);
  });

  test('a deleted operation is not created again', () async {
    await rent();
    await repo.createDue(DateTime(2026, 11));
    final first = (await created()).single;
    await TransactionsRepository(db).delete(first.id);

    expect(await repo.createDue(DateTime(2026, 11, 2)), 0);
    expect(await created(), isEmpty);
  });

  test('edits change only future operations; deleted rules stop', () async {
    final id = await rent();
    await repo.createDue(DateTime(2026, 11));
    final rule = (await repo.watchAll().first).single;
    expect(await repo.nextDate(rule), DateTime(2026, 11, 30));

    await repo.edit(
      id,
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(1300000, Currency.uah),
      start: DateTime(2026, 10, 31),
      frequency: RecurrenceFrequency.month,
    );
    await repo.createDue(DateTime(2026, 12));
    expect((await created()).map((t) => t.amountMinor), [1200000, 1300000]);

    await repo.delete(id);
    expect(await repo.createDue(DateTime(2027, 6)), 0);
    expect(await repo.watchAll().first, isEmpty);
  });

  test('rules of a deleted account are skipped', () async {
    await rent();
    await AccountsRepository(db).delete(card);
    expect(await repo.createDue(DateTime(2026, 12)), 0);
  });

  test('rule starting in the future has its start as the next date', () async {
    await rent(start: DateTime(2027, 1, 5));
    final rule = (await repo.watchAll().first).single;
    expect(await repo.nextDate(rule), DateTime(2027, 1, 5));
    expect(await repo.createDue(DateTime(2026, 12, 7)), 0);
  });

  test('rejects non-positive amounts', () {
    expect(
      () => repo.create(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(0, Currency.uah),
        start: DateTime(2026),
        frequency: RecurrenceFrequency.month,
      ),
      throwsArgumentError,
    );
  });

  test('upcoming payments are sorted and follow new operations', () async {
    await rent(start: DateTime(2027, 3));
    await repo.create(
      type: TransactionType.income,
      accountId: card,
      amount: const Money(100, Currency.uah),
      start: DateTime(2026, 11, 20),
      frequency: RecurrenceFrequency.week,
    );
    var upcoming = await repo.watchUpcoming().first;
    expect(upcoming.map((p) => p.next), [
      DateTime(2026, 11, 20),
      DateTime(2027, 3),
    ]);

    await repo.createDue(DateTime(2026, 11, 28));
    upcoming = await repo.watchUpcoming().first;
    expect(upcoming.first.next, DateTime(2026, 12, 4));
  });
}
