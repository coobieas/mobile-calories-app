import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/transactions/presentation/transaction_tile.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DashboardScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: ListView(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: AsyncValueView(
                value: ref.watch(accountsWithBalanceProvider),
                data: (accounts) {
                  // Until exchange rates land, totals are shown per currency.
                  final totals = <String, Money>{};
                  for (final a in accounts) {
                    totals.update(
                      a.currency.code,
                      (sum) => sum + a.balance,
                      ifAbsent: () => a.balance,
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dashboardTotal,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      if (totals.isEmpty)
                        Text(l10n.accountsEmpty)
                      else
                        for (final total in totals.values)
                          Text(
                            total.format(locale: locale),
                            style: theme.textTheme.headlineSmall,
                          ),
                    ],
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.dashboardRecent,
              style: theme.textTheme.titleMedium,
            ),
          ),
          AsyncValueView(
            value: ref.watch(recentTransactionsProvider),
            data: (transactions) {
              if (transactions.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.transactionsEmpty),
                );
              }
              return Column(
                children: [
                  for (final t in transactions.take(5))
                    TransactionTile(transaction: t),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
