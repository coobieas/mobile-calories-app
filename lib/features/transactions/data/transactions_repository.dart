import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(ref.watch(appDatabaseProvider)),
);

class TransactionsRepository {
  new(this._db);

  final AppDatabase _db;

  /// Records an income or expense and returns its id.
  ///
  /// [amount] must be positive and in the account's currency.
  Future<String> add({
    required TransactionType type,
    required String accountId,
    required Money amount,
    required DateTime occurredAt,
    String? categoryId,
    String? note,
  }) async {
    _checkPositive(amount);
    await _checkAccountCurrency(accountId, amount);
    final row = await _db
        .into(_db.transactions)
        .insertReturning(
          TransactionsCompanion.insert(
            type: type,
            accountId: accountId,
            categoryId: Value(categoryId),
            amountMinor: amount.minor,
            currency: amount.currency.code,
            occurredAt: occurredAt,
            note: Value(_cleanNote(note)),
          ),
        );
    return row.id;
  }

  /// Moves money between two accounts and returns the transfer group id.
  ///
  /// For accounts in different currencies pass both real amounts: [sent] in
  /// the source currency and [received] in the destination currency. The
  /// exchange rate is fixed by the operation itself.
  Future<String> addTransfer({
    required String fromAccountId,
    required String toAccountId,
    required Money sent,
    required DateTime occurredAt,
    Money? received,
    String? note,
  }) async {
    if (fromAccountId == toAccountId) {
      throw ArgumentError('Cannot transfer to the same account');
    }
    final incoming = received ?? sent;
    _checkPositive(sent);
    _checkPositive(incoming);
    final groupId = newId();
    await _db.transaction(() async {
      await _checkAccountCurrency(fromAccountId, sent);
      await _checkAccountCurrency(toAccountId, incoming);
      await _db.batch((b) {
        b.insertAll(_db.transactions, [
          TransactionsCompanion.insert(
            type: TransactionType.expense,
            accountId: fromAccountId,
            amountMinor: sent.minor,
            currency: sent.currency.code,
            occurredAt: occurredAt,
            note: Value(_cleanNote(note)),
            transferGroupId: Value(groupId),
          ),
          TransactionsCompanion.insert(
            type: TransactionType.income,
            accountId: toAccountId,
            amountMinor: incoming.minor,
            currency: incoming.currency.code,
            occurredAt: occurredAt,
            note: Value(_cleanNote(note)),
            transferGroupId: Value(groupId),
          ),
        ]);
      });
    });
    return groupId;
  }

  /// Soft-deletes an operation. Deleting one leg of a transfer deletes both.
  Future<void> delete(String id) {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.transactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return;
      final now = DateTime.now();
      final query = _db.update(_db.transactions);
      final groupId = row.transferGroupId;
      if (groupId != null) {
        query.where((t) => t.transferGroupId.equals(groupId));
      } else {
        query.where((t) => t.id.equals(id));
      }
      await query.write(
        TransactionsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
    });
  }

  /// Latest operations first, without deleted ones.
  Stream<List<TransactionRow>> watchRecent({int limit = 50}) {
    final query = _db.select(_db.transactions)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ])
      ..limit(limit);
    return query.watch();
  }

  void _checkPositive(Money amount) {
    if (amount.minor <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive');
    }
  }

  Future<void> _checkAccountCurrency(String accountId, Money amount) async {
    final account =
        await (_db.select(_db.accounts)
              ..where((a) => a.id.equals(accountId) & a.deletedAt.isNull()))
            .getSingleOrNull();
    if (account == null) {
      throw ArgumentError.value(accountId, 'accountId', 'Account not found');
    }
    if (account.currency != amount.currency.code) {
      throw ArgumentError(
        'Amount is in ${amount.currency.code}, '
        'but the account is in ${account.currency}',
      );
    }
  }

  String? _cleanNote(String? note) {
    final trimmed = note?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
