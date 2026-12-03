import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/budgets/data/budgets_repository.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AccountsRepository accounts;
  late TransactionsRepository tx;
  late String card;
  late String usd;
  final day = DateTime(2026, 12, 3, 12);

  setUp(() async {
    db = createTestDatabase();
    accounts = AccountsRepository(db);
    tx = TransactionsRepository(db);
    card = await accounts.create(
      name: 'Card',
      type: AccountType.card,
      initialBalance: const Money(0, Currency.uah),
    );
    usd = await accounts.create(
      name: 'USD',
      type: AccountType.cash,
      initialBalance: const Money(0, Currency.usd),
    );
  });
  tearDown(() => db.close());

  test('details show a transfer once with both sides', () async {
    await tx.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(500, Currency.uah),
      occurredAt: day,
      categoryId: stableId('category:food'),
    );
    await tx.addTransfer(
      fromAccountId: card,
      toAccountId: usd,
      sent: const Money(4100, Currency.uah),
      received: const Money(100, Currency.usd),
      occurredAt: day.add(const Duration(hours: 1)),
    );
    final items = await tx.watchDetails().first;
    expect(items, hasLength(2));
    final transfer = items.first;
    expect(transfer.isTransfer, isTrue);
    expect(transfer.accountName, 'Card');
    expect(transfer.counterpartAccountName, 'USD');
    expect(transfer.counterpartAmount, const Money(100, Currency.usd));
    expect(items.last.category?.name, 'Продукты');

    // Filter by the receiving account still finds the transfer.
    final forUsd = await tx.watchDetails(accountId: usd).first;
    expect(forUsd.single.isTransfer, isTrue);
  });

  test('date range filter uses local months', () async {
    await tx.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(1, Currency.uah),
      occurredAt: DateTime(2026, 11, 30, 23, 59),
    );
    await tx.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(2, Currency.uah),
      occurredAt: DateTime(2026, 12, 1, 0, 1),
    );
    final dec = await tx.watchDetails(range: DateRange.month(day)).first;
    expect(dec.single.amount.minor, 2);
    final nov = await tx.getInRange(DateRange.month(DateTime(2026, 11, 15)));
    expect(nov.single.amountMinor, 1);
  });

  test('update changes an operation and its timestamp', () async {
    final id = await tx.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(500, Currency.uah),
      occurredAt: day,
    );
    final before = (await tx.findById(id))!;
    await tx.update(
      id,
      type: TransactionType.income,
      accountId: card,
      amount: const Money(700, Currency.uah),
      occurredAt: day,
      note: 'refund',
    );
    final after = (await tx.findById(id))!;
    expect(after.type, TransactionType.income);
    expect(after.amountMinor, 700);
    expect(after.note, 'refund');
    expect(after.updatedAt.isBefore(before.updatedAt), isFalse);
  });

  test('updateTransfer rewrites both legs', () async {
    final group = await tx.addTransfer(
      fromAccountId: card,
      toAccountId: usd,
      sent: const Money(4100, Currency.uah),
      received: const Money(100, Currency.usd),
      occurredAt: day,
    );
    await tx.updateTransfer(
      group,
      fromAccountId: card,
      toAccountId: usd,
      sent: const Money(8200, Currency.uah),
      received: const Money(200, Currency.usd),
      occurredAt: day,
    );
    final legs = await tx.transferLegs(group);
    expect(legs.map((l) => l.amountMinor), [8200, 200]);
    final balances = {
      for (final a in await accounts.watchAllWithBalance().first)
        a.account.name: a.balanceMinor,
    };
    expect(balances, {'Card': -8200, 'USD': 200});
    expect(
      () => tx.update(
        legs.first.id,
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(1, Currency.uah),
        occurredAt: day,
      ),
      throwsArgumentError,
    );
  });

  test('categories: create, subcategory rules, archive', () async {
    final repo = CategoriesRepository(db);
    final parent = await repo.create(name: 'Pets', kind: CategoryKind.expense);
    final child = await repo.create(
      name: 'Vet',
      kind: CategoryKind.expense,
      parentId: parent,
    );
    expect(
      () => repo.create(
        name: 'Deep',
        kind: CategoryKind.expense,
        parentId: child,
      ),
      throwsArgumentError,
    );
    expect(
      () => repo.create(
        name: 'Mixed',
        kind: CategoryKind.income,
        parentId: parent,
      ),
      throwsArgumentError,
    );
    await repo.archive(parent);
    final active = await repo.watchAll().first;
    expect(active.map((c) => c.id), isNot(contains(parent)));
    expect(active.map((c) => c.id), isNot(contains(child)));
    final everything = await repo.watchEverything().first;
    expect(everything.map((c) => c.id), containsAll([parent, child]));
  });

  test('budgets: create, edit, delete', () async {
    final repo = BudgetsRepository(db);
    final id = await repo.create(limit: const Money(100000, Currency.uah));
    await repo.edit(
      id,
      limit: const Money(50000, Currency.uah),
      categoryId: stableId('category:food'),
    );
    var all = await repo.watchAll().first;
    expect(all.single.amountMinor, 50000);
    expect(all.single.categoryId, stableId('category:food'));
    expect(
      () => repo.create(limit: const Money(0, Currency.uah)),
      throwsArgumentError,
    );
    await repo.delete(id);
    all = await repo.watchAll().first;
    expect(all, isEmpty);
  });

  test('settings: base currency, lock, backup date', () async {
    final repo = SettingsRepository(db);
    await repo.setBaseCurrency(Currency.usd);
    await repo.setLockEnabled(enabled: true);
    await repo.setLockTimeout(const Duration(minutes: 5));
    await repo.markBackupDone(DateTime(2026, 12, 3));
    final s = await repo.get();
    expect(s.baseCurrency, 'USD');
    expect(s.pinEnabled, isTrue);
    expect(s.lockTimeoutSeconds, 300);
    expect(s.lastBackupAt?.toLocal(), DateTime(2026, 12, 3));
  });
}
