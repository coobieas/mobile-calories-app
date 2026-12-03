import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  test('seeds default categories with stable ids', () async {
    final rows = await db.select(db.categories).get();
    expect(rows, hasLength(defaultCategories.length));
    expect(
      rows.map((r) => r.id),
      contains(stableId('category:food')),
      reason: 'system category ids must be identical on every device',
    );
    expect(rows.where((r) => r.kind == CategoryKind.income), isNotEmpty);
    expect(rows.where((r) => r.kind == CategoryKind.expense), isNotEmpty);
  });

  test('creates the settings row with defaults', () async {
    final settings = await db.select(db.settings).getSingle();
    expect(settings.id, localUserId);
    expect(settings.baseCurrency, 'UAH');
    expect(settings.firstDayOfWeek, 1);
    expect(settings.pinEnabled, isFalse);
  });

  test('fills sync columns on insert', () async {
    final account = await db
        .into(db.accounts)
        .insertReturning(
          AccountsCompanion.insert(
            name: 'Cash',
            type: AccountType.cash,
            currency: 'UAH',
          ),
        );
    expect(account.id, hasLength(36));
    expect(account.userId, localUserId);
    expect(account.deletedAt, isNull);
    expect(account.updatedAt, isNotNull);
  });

  test('enforces foreign keys', () async {
    await expectLater(
      db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              type: TransactionType.expense,
              accountId: 'missing',
              amountMinor: 100,
              currency: 'UAH',
              occurredAt: DateTime(2026),
            ),
          ),
      throwsA(isA<Exception>()),
    );
  });

  test('rejects non-positive amounts', () async {
    final account = await db
        .into(db.accounts)
        .insertReturning(
          AccountsCompanion.insert(
            name: 'Cash',
            type: AccountType.cash,
            currency: 'UAH',
          ),
        );
    await expectLater(
      db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              type: TransactionType.expense,
              accountId: account.id,
              amountMinor: 0,
              currency: 'UAH',
              occurredAt: DateTime(2026),
            ),
          ),
      throwsA(isA<Exception>()),
    );
  });

  test('stores dates as ISO text for Postgres compatibility', () async {
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            name: 'Cash',
            type: AccountType.cash,
            currency: 'UAH',
          ),
        );
    final row = await db
        .customSelect('SELECT typeof(created_at) AS t FROM accounts')
        .getSingle();
    expect(row.read<String>('t'), 'text');
  });
}
