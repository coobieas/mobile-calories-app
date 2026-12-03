import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final recentTransactionsProvider = StreamProvider<List<TransactionRow>>(
  (ref) => ref.watch(transactionsRepositoryProvider).watchRecent(),
);
