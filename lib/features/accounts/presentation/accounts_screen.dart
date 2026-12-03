import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/accounts/domain/account_with_balance.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/accounts/presentation/add_account_sheet.dart';
import 'package:finance_app/features/transactions/presentation/transaction_form_screen.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AccountsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navAccounts),
        actions: [
          IconButton(
            tooltip: l10n.transfer,
            icon: const Icon(Icons.swap_horiz),
            onPressed: () =>
                context.push(Routes.newTransaction, extra: EntryKind.transfer),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Tabs stay alive in the shell, so default hero tags would clash.
        heroTag: null,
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
              final color = item.account.color == null
                  ? Theme.of(context).colorScheme.primary
                  : Color(item.account.color!);
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(
                    iconByName(item.account.icon ?? 'account_balance_wallet'),
                    color: color,
                  ),
                ),
                title: Text(item.account.name),
                subtitle: Text(item.currency.code),
                trailing: Text(
                  item.balance.format(locale: locale),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: item.balance.isNegative
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
                ),
                onTap: () => _showActions(context, ref, item),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showActions(
    BuildContext context,
    WidgetRef ref,
    AccountWithBalance item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.rename),
              onTap: () => Navigator.of(context).pop('rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.delete),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    final repo = ref.read(accountsRepositoryProvider);
    switch (action) {
      case 'rename':
        final name = await _askName(context, item.account.name);
        if (name != null && name.trim().isNotEmpty) {
          await repo.rename(item.account.id, name);
        }
      case 'delete':
        final ok = await confirmAction(
          context,
          title: l10n.deleteAccount,
          message: l10n.deleteAccountMessage,
        );
        if (ok) await repo.delete(item.account.id);
    }
  }

  Future<String?> _askName(BuildContext context, String current) {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.rename),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.accountName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}
