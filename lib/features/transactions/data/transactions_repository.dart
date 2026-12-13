import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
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
  }) {
    _checkPositive(amount);
    return _db.transaction(() async {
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
              occurredAt: occurredAt.toUtc(),
              note: Value(_cleanNote(note)),
            ),
          );
      return row.id;
    });
  }

  /// Changes an income or expense. Transfers use [updateTransfer].
  Future<void> update(
    String id, {
    required TransactionType type,
    required String accountId,
    required Money amount,
    required DateTime occurredAt,
    String? categoryId,
    String? note,
  }) async {
    _checkPositive(amount);
    await _db.transaction(() async {
      final existing = await findById(id);
      if (existing == null) throw ArgumentError.value(id, 'id', 'Not found');
      if (existing.transferGroupId != null) {
        throw ArgumentError('Use updateTransfer for transfers');
      }
      await _checkAccountCurrency(accountId, amount);
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          type: Value(type),
          accountId: Value(accountId),
          categoryId: Value(categoryId),
          amountMinor: Value(amount.minor),
          currency: Value(amount.currency.code),
          occurredAt: Value(occurredAt.toUtc()),
          note: Value(_cleanNote(note)),
          updatedAt: Value(nowUtc()),
        ),
      );
    });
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
    final incoming = _checkTransfer(fromAccountId, toAccountId, sent, received);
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
            occurredAt: occurredAt.toUtc(),
            note: Value(_cleanNote(note)),
            transferGroupId: Value(groupId),
          ),
          TransactionsCompanion.insert(
            type: TransactionType.income,
            accountId: toAccountId,
            amountMinor: incoming.minor,
            currency: incoming.currency.code,
            occurredAt: occurredAt.toUtc(),
            note: Value(_cleanNote(note)),
            transferGroupId: Value(groupId),
          ),
        ]);
      });
    });
    return groupId;
  }

  /// Rewrites both legs of a transfer.
  Future<void> updateTransfer(
    String groupId, {
    required String fromAccountId,
    required String toAccountId,
    required Money sent,
    required DateTime occurredAt,
    Money? received,
    String? note,
  }) async {
    final incoming = _checkTransfer(fromAccountId, toAccountId, sent, received);
    await _db.transaction(() async {
      await _checkAccountCurrency(fromAccountId, sent);
      await _checkAccountCurrency(toAccountId, incoming);
      final legs = await transferLegs(groupId);
      if (legs.length != 2) {
        throw ArgumentError.value(groupId, 'groupId', 'Transfer not found');
      }
      final now = nowUtc();
      for (final leg in legs) {
        final outgoing = leg.type == TransactionType.expense;
        final money = outgoing ? sent : incoming;
        await (_db.update(
          _db.transactions,
        )..where((t) => t.id.equals(leg.id))).write(
          TransactionsCompanion(
            accountId: Value(outgoing ? fromAccountId : toAccountId),
            amountMinor: Value(money.minor),
            currency: Value(money.currency.code),
            occurredAt: Value(occurredAt.toUtc()),
            note: Value(_cleanNote(note)),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  /// Soft-deletes an operation. Deleting one leg of a transfer deletes both.
  Future<void> delete(String id) {
    return _db.transaction(() async {
      final row = await findById(id);
      if (row == null) return;
      final now = nowUtc();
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

  /// Undoes [delete]: brings back the operation (both legs of a transfer)
  /// removed in that same deletion.
  Future<void> restore(String id) {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.transactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      final deletedAt = row?.deletedAt;
      if (row == null || deletedAt == null) return;
      final query = _db.update(_db.transactions)
        ..where((t) => t.deletedAt.equals(deletedAt));
      final groupId = row.transferGroupId;
      if (groupId != null) {
        query.where((t) => t.transferGroupId.equals(groupId));
      } else {
        query.where((t) => t.id.equals(id));
      }
      await query.write(
        TransactionsCompanion(
          deletedAt: const Value(null),
          updatedAt: Value(nowUtc()),
        ),
      );
    });
  }

  Future<TransactionRow?> findById(String id) {
    return (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
  }

  /// Both legs of a transfer: the outgoing (`expense`) leg first.
  Future<List<TransactionRow>> transferLegs(String groupId) async {
    final legs =
        await (_db.select(_db.transactions)..where(
              (t) => t.transferGroupId.equals(groupId) & t.deletedAt.isNull(),
            ))
            .get();
    int rank(TransactionRow t) => t.type == TransactionType.expense ? 0 : 1;
    return legs..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  /// Latest operations first, without deleted ones (raw rows, both legs).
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

  /// Operations for lists, newest first. Transfers appear once.
  ///
  /// [range] limits by date, [accountId] keeps operations touching that
  /// account (including either side of a transfer).
  Stream<List<TransactionDetails>> watchDetails({
    DateRange? range,
    String? accountId,
    int? limit,
  }) {
    final t = _db.transactions;
    final other = _db.alias(_db.transactions, 'other_leg');
    final otherAccount = _db.alias(_db.accounts, 'other_account');

    final query =
        _db.select(t).join([
            innerJoin(_db.accounts, _db.accounts.id.equalsExp(t.accountId)),
            leftOuterJoin(
              _db.categories,
              _db.categories.id.equalsExp(t.categoryId),
            ),
            leftOuterJoin(
              other,
              other.transferGroupId.equalsExp(t.transferGroupId) &
                  other.id.equalsExp(t.id).not() &
                  other.deletedAt.isNull(),
            ),
            leftOuterJoin(
              otherAccount,
              otherAccount.id.equalsExp(other.accountId),
            ),
          ])
          ..where(
            t.deletedAt.isNull() &
                // Show a transfer once, by its outgoing leg.
                (t.transferGroupId.isNull() |
                    t.type.equalsValue(TransactionType.expense)),
          )
          ..orderBy([
            OrderingTerm.desc(t.occurredAt),
            OrderingTerm.desc(t.createdAt),
          ]);
    if (range != null) {
      query.where(
        t.occurredAt.isBiggerOrEqualValue(range.startUtc) &
            t.occurredAt.isSmallerThanValue(range.endUtc),
      );
    }
    if (accountId != null) {
      query.where(
        t.accountId.equals(accountId) | other.accountId.equals(accountId),
      );
    }
    if (limit != null) query.limit(limit);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          () {
            final otherLeg = row.readTableOrNull(other);
            return TransactionDetails(
              transaction: row.readTable(t),
              accountName: row.readTable(_db.accounts).name,
              category: row.readTableOrNull(_db.categories),
              counterpartAccountName: row.readTableOrNull(otherAccount)?.name,
              counterpartAccountId: otherLeg?.accountId,
              counterpartAmount: otherLeg == null
                  ? null
                  : Money(otherLeg.amountMinor, Currency.of(otherLeg.currency)),
            );
          }(),
      ],
    );
  }

  /// Non-deleted operations in [range], both transfer legs included.
  Future<List<TransactionRow>> getInRange(DateRange range) {
    return (_db.select(_db.transactions)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.occurredAt.isBiggerOrEqualValue(range.startUtc) &
              t.occurredAt.isSmallerThanValue(range.endUtc),
        ))
        .get();
  }

  /// Live version of [getInRange], for reports and budgets.
  Stream<List<TransactionRow>> watchInRange(DateRange range) {
    return (_db.select(_db.transactions)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.occurredAt.isBiggerOrEqualValue(range.startUtc) &
              t.occurredAt.isSmallerThanValue(range.endUtc),
        ))
        .watch();
  }

  Money _checkTransfer(String from, String to, Money sent, Money? received) {
    if (from == to) {
      throw ArgumentError('Cannot transfer to the same account');
    }
    final incoming = received ?? sent;
    _checkPositive(sent);
    _checkPositive(incoming);
    return incoming;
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
