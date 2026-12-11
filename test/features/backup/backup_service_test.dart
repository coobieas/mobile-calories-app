import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/backup/data/backup_service.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase source;
  late AppDatabase target;

  setUp(() {
    source = createTestDatabase();
    target = createTestDatabase();
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  // Few PBKDF2 rounds keep the tests fast; the format stores the count.
  BackupService service(AppDatabase db) => BackupService(db, iterations: 1000);

  Future<void> seed(AppDatabase db) async {
    final accounts = AccountsRepository(db);
    final tx = TransactionsRepository(db);
    final a = await accounts.create(
      name: 'Картка',
      type: AccountType.card,
      initialBalance: const Money(100000, Currency.uah),
    );
    final b = await accounts.create(
      name: 'Cash USD',
      type: AccountType.cash,
      initialBalance: const Money(0, Currency.usd),
    );
    await tx.add(
      type: TransactionType.expense,
      accountId: a,
      amount: const Money(12550, Currency.uah),
      occurredAt: DateTime(2026, 12, 1, 9),
      note: 'Сільпо',
    );
    await tx.addTransfer(
      fromAccountId: a,
      toAccountId: b,
      sent: const Money(41000, Currency.uah),
      received: const Money(1000, Currency.usd),
      occurredAt: DateTime(2026, 12, 2),
    );
  }

  test('round trip restores every row exactly', () async {
    await seed(source);
    final bytes = await service(source).create('correct horse');

    // Target has its own data that must be replaced.
    await AccountsRepository(target).create(
      name: 'Other',
      type: AccountType.cash,
      initialBalance: const Money(1, Currency.eur),
    );
    await service(target).restore(bytes, 'correct horse');

    Future<List<Map<String, Object?>>> dump(
      AppDatabase db,
      String table,
    ) async => [
      for (final r
          in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
        r.data,
    ];
    for (final table in [
      'accounts',
      'categories',
      'transactions',
      'settings',
      'budgets',
      'exchange_rates',
      'recurring_rules',
    ]) {
      expect(
        await dump(target, table),
        await dump(source, table),
        reason: table,
      );
    }
  });

  test('the file is encrypted', () async {
    await seed(source);
    final bytes = await service(source).create('pw-12345');
    final text = utf8.decode(bytes);
    expect(text, isNot(contains('Сільпо')));
    expect(text, isNot(contains('Cash USD')));
    final json = jsonDecode(text) as Map<String, dynamic>;
    expect(json['format'], 'finbackup');
    expect(json['cipher'], 'AES-256-GCM');
  });

  test('wrong password is reported and nothing changes', () async {
    await seed(source);
    final bytes = await service(source).create('right');
    await expectLater(
      service(target).restore(bytes, 'wrong'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.wrongPassword,
        ),
      ),
    );
    expect(await target.select(target.accounts).get(), isEmpty);
  });

  test('tampered ciphertext is rejected', () async {
    await seed(source);
    final bytes = await service(source).create('pw');
    final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    final data = base64Decode(json['ciphertext'] as String);
    data[0] ^= 1;
    json['ciphertext'] = base64Encode(data);
    await expectLater(
      service(target)
          .restore(Uint8List.fromList(utf8.encode(jsonEncode(json))), 'pw'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.wrongPassword,
        ),
      ),
    );
  });

  test('random files are rejected as invalid', () async {
    await expectLater(
      service(target).restore(Uint8List.fromList(utf8.encode('hello')), 'pw'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.invalidFile,
        ),
      ),
    );
  });

  test('backups from a newer schema are refused', () async {
    final newer = _NewerDb();
    addTearDown(newer.close);
    final bytes = await BackupService(newer, iterations: 1000).create('pw');
    await expectLater(
      service(target).restore(bytes, 'pw'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.newerVersion,
        ),
      ),
    );
  });

  test(
    'a backup with broken references leaves current data untouched',
    () async {
      await seed(source);
      // Simulate a damaged backup: an operation pointing to a missing account.
      await source.customStatement('PRAGMA foreign_keys = OFF');
      await source.customStatement(
        'INSERT INTO transactions (id, user_id, created_at, updated_at, type, '
        "account_id, amount_minor, currency, occurred_at) VALUES ('orphan', "
        "'local', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z', "
        "'expense', 'missing-account', 100, 'UAH', '2026-12-01T00:00:00.000Z')",
      );
      final bytes = await service(source).create('pw');

      await AccountsRepository(target).create(
        name: 'Keep me',
        type: AccountType.cash,
        initialBalance: const Money(1, Currency.uah),
      );
      await expectLater(
        service(target).restore(bytes, 'pw'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.error,
            'error',
            BackupError.invalidFile,
          ),
        ),
      );
      final names = [
        for (final a in await target.select(target.accounts).get()) a.name,
      ];
      expect(names, ['Keep me']);
    },
  );

  test('a backup with an unknown currency is rejected', () async {
    await source.customStatement(
      'INSERT INTO accounts (id, user_id, created_at, updated_at, name, type, '
      "currency) VALUES ('x', 'local', '2026-12-01T00:00:00.000Z', "
      "'2026-12-01T00:00:00.000Z', 'Odd', 'cash', 'XYZ')",
    );
    final bytes = await service(source).create('pw');
    await expectLater(
      service(target).restore(bytes, 'pw'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.invalidFile,
        ),
      ),
    );
  });

  test('empty password is not allowed', () {
    expect(() => service(source).create(''), throwsArgumentError);
  });
}

/// A database that reports a schema version from the future.
class _NewerDb extends AppDatabase {
  new() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 99;
}
