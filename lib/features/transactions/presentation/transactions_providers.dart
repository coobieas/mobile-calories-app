import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Latest operations for the dashboard.
final recentTransactionsProvider = StreamProvider<List<TransactionDetails>>(
  (ref) => ref.watch(transactionsRepositoryProvider).watchDetails(limit: 5),
);

/// Operations of one month for the list screen.
final monthTransactionsProvider =
    StreamProvider.family<List<TransactionDetails>, DateRange>(
      (ref, month) =>
          ref.watch(transactionsRepositoryProvider).watchDetails(range: month),
    );

/// Raw operations of a period (both transfer legs) for reports and budgets.
final periodRowsProvider =
    StreamProvider.family<List<TransactionRow>, DateRange>(
      (ref, range) =>
          ref.watch(transactionsRepositoryProvider).watchInRange(range),
    );
