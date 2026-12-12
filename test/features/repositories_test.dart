import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AccountsRepository accounts;
  late TransactionsRepository transactions;
  final day = DateTime(2026, 12, 3);

  setUp(() {
    db = createTestDatabase();
    accounts = AccountsRepository(db);
    transactions = TransactionsRepository(db);
  });
  tearDown(() => db.close());

  Future<Map<String, int>> balances() async {
    final list = await accounts.watchAllWithBalance().first;
    return {for (final a in list) a.account.name: a.balanceMinor};
  }

  Future<String> createAccount(
    String name,
    Currency currency, [
    int initial = 0,
  ]) {
    return accounts.create(
      name: name,
      type: AccountType.card,
      initialBalance: Money(initial, currency),
    );
  }

  test('balance = initial + income - expense', () async {
    final card = await createAccount('Card', Currency.uah, 100000);
    await transactions.add(
      type: TransactionType.income,
      accountId: card,
      amount: const Money(50000, Currency.uah),
      occurredAt: day,
      categoryId: stableId('category:salary'),
    );
    await transactions.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(12550, Currency.uah),
      occurredAt: day,
      categoryId: stableId('category:food'),
      note: '  groceries ',
    );
    expect(await balances(), {'Card': 137450});

    final recent = await transactions.watchRecent().first;
    expect(recent.map((t) => t.note), contains('groceries'));
  });

  test('transfer between currencies moves both real amounts', () async {
    final usd = await createAccount('USD', Currency.usd, 50000);
    final uah = await createAccount('UAH', Currency.uah);
    final group = await transactions.addTransfer(
      fromAccountId: usd,
      toAccountId: uah,
      sent: const Money(10000, Currency.usd),
      received: const Money(415000, Currency.uah),
      occurredAt: day,
    );
    expect(await balances(), {'USD': 40000, 'UAH': 415000});

    final legs = await transactions.watchRecent().first;
    expect(legs, hasLength(2));
    expect(legs.every((t) => t.transferGroupId == group), isTrue);
  });

  test('deleting one transfer leg deletes both', () async {
    final a = await createAccount('A', Currency.uah, 1000);
    final b = await createAccount('B', Currency.uah);
    await transactions.addTransfer(
      fromAccountId: a,
      toAccountId: b,
      sent: const Money(400, Currency.uah),
      occurredAt: day,
    );
    final leg = (await transactions.watchRecent().first).first;
    await transactions.delete(leg.id);

    expect(await transactions.watchRecent().first, isEmpty);
    expect(await balances(), {'A': 1000, 'B': 0});
    // Soft delete: rows stay for sync.
    expect(await db.select(db.transactions).get(), hasLength(2));
  });

  test(
    'rejects wrong currency, non-positive amounts and self-transfer',
    () async {
      final card = await createAccount('Card', Currency.uah);
      expect(
        () => transactions.add(
          type: TransactionType.expense,
          accountId: card,
          amount: const Money(100, Currency.usd),
          occurredAt: day,
        ),
        throwsArgumentError,
      );
      expect(
        () => transactions.add(
          type: TransactionType.expense,
          accountId: card,
          amount: const Money(0, Currency.uah),
          occurredAt: day,
        ),
        throwsArgumentError,
      );
      expect(
        () => transactions.addTransfer(
          fromAccountId: card,
          toAccountId: card,
          sent: const Money(100, Currency.uah),
          occurredAt: day,
        ),
        throwsArgumentError,
      );
      expect(await transactions.watchRecent().first, isEmpty);
    },
  );

  test('a failed transfer leaves no half-written legs', () async {
    final uah = await createAccount('UAH', Currency.uah, 1000);
    final usd = await createAccount('USD', Currency.usd);
    await expectLater(
      transactions.addTransfer(
        fromAccountId: uah,
        toAccountId: usd,
        sent: const Money(100, Currency.uah),
        // Missing `received` in USD: currency check fails on the second leg.
        occurredAt: day,
      ),
      throwsArgumentError,
    );
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('deleted and archived accounts are hidden', () async {
    final a = await createAccount('A', Currency.uah);
    await createAccount('B', Currency.uah);
    await accounts.delete(a);
    expect((await balances()).keys, ['B']);
    expect(await accounts.findById(a), isNull);
  });

  test('correcting the balance changes the start, not the reports', () async {
    final card = await createAccount('Card', Currency.uah, 100000);
    await transactions.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(30000, Currency.uah),
      occurredAt: day,
    );
    await accounts.adjustBalance(card, const Money(-5050, Currency.uah));
    expect(await balances(), {'Card': -5050});
    expect((await accounts.findById(card))!.initialBalanceMinor, 24950);
    expect(await db.select(db.transactions).get(), hasLength(1));

    expect(
      () => accounts.adjustBalance(card, const Money(1, Currency.usd)),
      throwsArgumentError,
    );
  });

  test('archived accounts move to their own list and back', () async {
    final a = await createAccount('A', Currency.uah, 500);
    await createAccount('B', Currency.uah);
    await accounts.setArchived(a, archived: true);
    expect((await balances()).keys, ['B']);
    final archived = await accounts.watchArchived().first;
    expect(archived.single.account.name, 'A');
    expect(archived.single.balanceMinor, 500);

    await accounts.setArchived(a, archived: false);
    expect((await balances()).keys, ['A', 'B']);
    expect(await accounts.watchArchived().first, isEmpty);
  });

  test('restore undoes exactly the last deletion', () async {
    final card = await createAccount('Card', Currency.uah);
    final cash = await createAccount('Cash', Currency.uah);
    final id = await transactions.addTransfer(
      fromAccountId: card,
      toAccountId: cash,
      sent: const Money(1000, Currency.uah),
      occurredAt: day,
    );
    final legs = await transactions.transferLegs(id);
    await transactions.delete(legs.last.id);
    expect(await balances(), {'Card': 0, 'Cash': 0});

    await transactions.restore(legs.last.id);
    expect(await balances(), {'Card': -1000, 'Cash': 1000});

    // An operation deleted earlier is not brought back with another one.
    final a = await transactions.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(1, Currency.uah),
      occurredAt: day,
    );
    await transactions.delete(a);
    await transactions.restore(legs.first.id); // not deleted: no-op
    expect(await transactions.findById(a), isNull);
  });

  test('balances stream updates live', () async {
    final card = await createAccount('Card', Currency.uah);
    final stream = accounts.watchAllWithBalance().map(
      (list) => list.single.balanceMinor,
    );
    final expectation = expectLater(stream, emitsInOrder([0, -300]));
    await Future<void>.delayed(Duration.zero);
    await transactions.add(
      type: TransactionType.expense,
      accountId: card,
      amount: const Money(300, Currency.uah),
      occurredAt: day,
    );
    await expectation;
  });

  test('categories are listed by kind in order', () async {
    final expense = await CategoriesRepository(db)
        .watchByKind(CategoryKind.expense)
        .first;
    expect(expense.first.id, stableId('category:food'));
    expect(expense.every((c) => c.kind == CategoryKind.expense), isTrue);
  });
}
