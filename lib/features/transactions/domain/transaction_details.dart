import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';

/// One row for lists: an operation plus the names needed to show it.
///
/// A transfer is represented once, by its outgoing leg, with the receiving
/// account and amount in [counterpartAccountName] and [counterpartAmount].
class TransactionDetails {
  const new({
    required this.transaction,
    required this.accountName,
    this.category,
    this.counterpartAccountName,
    this.counterpartAccountId,
    this.counterpartAmount,
  });

  final TransactionRow transaction;
  final String accountName;
  final CategoryRow? category;
  final String? counterpartAccountName;
  final String? counterpartAccountId;
  final Money? counterpartAmount;

  String get id => transaction.id;
  bool get isTransfer => transaction.transferGroupId != null;
  bool get isIncome => transaction.type == TransactionType.income;

  Money get amount =>
      Money(transaction.amountMinor, Currency.of(transaction.currency));

  /// Positive for income, negative for expenses and outgoing transfers.
  Money get signedAmount => isIncome ? amount : -amount;
}
