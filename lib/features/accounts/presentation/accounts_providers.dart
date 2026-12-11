import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/accounts/domain/account_with_balance.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accountsWithBalanceProvider = StreamProvider<List<AccountWithBalance>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchAllWithBalance(),
);

final archivedAccountsProvider = StreamProvider<List<AccountWithBalance>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchArchived(),
);
