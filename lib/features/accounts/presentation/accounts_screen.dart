import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/accounts/presentation/add_account_sheet.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class AccountsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navAccounts)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddAccountSheet(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.accountsAdd),
      ),
      body: AsyncValueView(
        value: ref.watch(accountsWithBalanceProvider),
        data: (accounts) {
          if (accounts.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: l10n.accountsEmpty,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: accounts.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = accounts[index];
              return ListTile(
                leading: const Icon(Icons.account_balance_wallet),
                title: Text(item.account.name),
                subtitle: Text(item.currency.code),
                trailing: Text(
                  item.balance.format(locale: locale),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
