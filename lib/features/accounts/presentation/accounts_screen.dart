import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/money/money.dart';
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
          final archived =
              ref.watch(archivedAccountsProvider).value ?? const [];
          if (accounts.isEmpty && archived.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: l10n.accountsEmpty,
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final (i, item) in accounts.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _AccountTile(
                  item: item,
                  locale: locale,
                  onTap: () => _showActions(context, ref, item),
                ),
              ],
              if (archived.isNotEmpty)
                ExpansionTile(
                  key: const Key('archivedAccounts'),
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text('${l10n.archivedAccounts} (${archived.length})'),
                  children: [
                    for (final item in archived)
                      _AccountTile(
                        item: item,
                        locale: locale,
                        dimmed: true,
                        trailingAction: TextButton(
                          onPressed: () => ref
                              .read(accountsRepositoryProvider)
                              .setArchived(item.account.id, archived: false),
                          child: Text(l10n.unarchive),
                        ),
                      ),
                  ],
                ),
            ],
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
              key: const Key('accountOperations'),
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(l10n.accountOperations),
              onTap: () => Navigator.of(context).pop('operations'),
            ),
            ListTile(
              key: const Key('adjustBalance'),
              leading: const Icon(Icons.tune),
              title: Text(l10n.adjustBalance),
              onTap: () => Navigator.of(context).pop('adjust'),
            ),
            ListTile(
              key: const Key('archiveAccount'),
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(l10n.archiveAccount),
              onTap: () => Navigator.of(context).pop('archive'),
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
      case 'operations':
        await context.push(
          Routes.filteredTransactions(
            title: item.account.name,
            month: DateTime.now(),
            accountId: item.account.id,
          ),
        );
      case 'adjust':
        final current = await _askBalance(context, item);
        if (current != null) await repo.adjustBalance(item.account.id, current);
      case 'archive':
        final ok = await confirmAction(
          context,
          title: '${l10n.archiveAccount}?',
          message: l10n.archiveAccountMessage,
          confirmLabel: l10n.archiveAccount,
        );
        if (ok) await repo.setArchived(item.account.id, archived: true);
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

  Future<Money?> _askBalance(BuildContext context, AccountWithBalance item) {
    return showDialog<Money>(
      context: context,
      builder: (_) => _BalanceDialog(item: item),
    );
  }
}

class _BalanceDialog extends StatefulWidget {
  const new({required this.item});

  final AccountWithBalance item;

  @override
  State<_BalanceDialog> createState() => _BalanceDialogState();
}

class _BalanceDialogState extends State<_BalanceDialog> {
  late final _controller = TextEditingController(
    text: widget.item.balance.amount.toString(),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final money = Money.tryParse(_controller.text, widget.item.currency);
    if (money == null) {
      setState(() => _error = AppLocalizations.of(context).invalidAmount);
      return;
    }
    Navigator.of(context).pop(money);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.adjustBalance),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('balanceField'),
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(
              labelText: l10n.currentBalance,
              suffixText: widget.item.currency.code,
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.adjustBalanceHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('saveBalance'),
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  const new({
    required this.item,
    required this.locale,
    this.onTap,
    this.dimmed = false,
    this.trailingAction,
  });

  final AccountWithBalance item;
  final String locale;
  final VoidCallback? onTap;
  final bool dimmed;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = dimmed
        ? theme.colorScheme.outline
        : (item.account.color == null
              ? theme.colorScheme.primary
              : Color(item.account.color!));
    final balance = Text(
      item.balance.format(locale: locale),
      style: theme.textTheme.titleMedium?.copyWith(
        color: item.balance.isNegative ? theme.colorScheme.error : null,
      ),
    );
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(
          iconByName(item.account.icon ?? 'account_balance_wallet'),
          color: color,
        ),
      ),
      title: Text(item.account.name),
      subtitle: trailingAction == null
          ? Text(item.currency.code)
          : Text(
              '${item.currency.code} · ${item.balance.format(locale: locale)}',
            ),
      trailing: trailingAction ?? balance,
      onTap: onTap,
    );
  }
}
