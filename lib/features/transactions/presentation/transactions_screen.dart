import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/features/transactions/presentation/transaction_tile.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TransactionsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navTransactions)),
      body: AsyncValueView(
        value: ref.watch(recentTransactionsProvider),
        data: (transactions) {
          if (transactions.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              message: l10n.transactionsEmpty,
            );
          }
          return ListView.builder(
            itemCount: transactions.length,
            itemBuilder: (context, index) =>
                TransactionTile(transaction: transactions[index]),
          );
        },
      ),
    );
  }
}
