import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';

/// An account plus its current balance.
///
/// The balance is never stored: it is the initial balance plus all
/// non-deleted operations, so there is nothing to get out of sync.
class AccountWithBalance {
  const new(this.account, this.balanceMinor);

  final AccountRow account;
  final int balanceMinor;

  Currency get currency => Currency.of(account.currency);
  Money get balance => Money(balanceMinor, currency);
}
